class MarketDashboard
  DEFAULT_TICKERS = %w[AAPL MSFT NVDA].freeze
  OVERVIEW_TICKERS = %w[AAPL MSFT NVDA AMZN GOOG GOOGL META TSLA BRK-B JPM].freeze
  DAILY_REQUESTS = 120
  DEADLINE = 20

  def self.enabled?
    %w[development test].include?(Rails.env) && ENV["MARKET_DASHBOARD_ENABLED"] == "1"
  end

  def self.tickers(input, limit: 3)
    unless input.is_a?(String) && input.bytesize <= 220
      raise EquiblesClient::EvidenceError, "invalid_instrument"
    end
    values = input.split(",", -1).map { |value| value.strip.upcase.tr(".", "-") }
    unless values.length.between?(1, limit) && values.uniq == values &&
           values.all? { |value| value.match?(/\A[A-Z][A-Z0-9-]{0,19}\z/) }
      raise EquiblesClient::EvidenceError, "invalid_instrument"
    end
    values
  end

  def initialize(tickers: DEFAULT_TICKERS.join(","), api_key: ENV["EQUIBLES_API_KEY"], client_factory: nil)
    @tickers = self.class.tickers(tickers, limit: 10)
    @key = api_key.to_s.strip
    @digest = Digest::SHA256.hexdigest(@key)
    @requests = 0
    @errors = []
    @cache_hits = 0
    @provider_received_at = nil
    @client_factory = client_factory || ->(key, on_request, on_headers) {
      EquiblesClient.new(api_key: key, on_request: on_request, on_headers: on_headers)
    }
  end

  def call(mode: "manual", selected_ticker: nil)
    raise EquiblesClient::EvidenceError, "invalid_dashboard_mode" unless %w[manual leaders quotes detail].include?(mode)
    selected_ticker = self.class.tickers(selected_ticker, limit: 1).first if selected_ticker
    prepare!
    if mode != "manual"
      profiles = if mode == "leaders"
        capture("Company profiles") { cached(:profiles, OVERVIEW_TICKERS) }
      elsif mode == "detail"
        capture("Company profile") { cached(:profiles, @tickers) }
      end
      symbols = mode == "leaders" ? OVERVIEW_TICKERS : @tickers
      symbols = symbols + [selected_ticker] if mode == "quotes" && selected_ticker && !symbols.include?(selected_ticker)
      readings = symbols.empty? ? {} : (capture("Batch quotes") { cached(:snapshots, symbols) } || {})
      stocks = symbols.map do |ticker|
        reading = readings[ticker]
        if reading.nil? || reading[:error]
          @errors << "#{ticker} quote: #{reading&.[](:error)&.humanize || 'Unavailable'}."
        end
        { ticker: ticker, name: profiles&.dig(ticker, "name") || ticker,
          quote: reading&.[](:quote) }
      end
      if mode == "leaders"
        stocks.first(5).each do |stock|
          stock[:history] = capture("#{stock[:ticker]} history") { cached(:history, stock[:ticker]) }
        end
      end
      selected = nil
      if %w[leaders detail].include?(mode) && stocks.any?
        chosen = selected_ticker ? stocks.find { |stock| stock[:ticker] == selected_ticker } : stocks.first
        if chosen.nil? && selected_ticker
          profile = capture("Selected company profile") { cached(:profiles, [selected_ticker]) }
          reading = capture("Selected quote") { cached(:snapshots, [selected_ticker]) }&.[](selected_ticker)
          @errors << "#{selected_ticker} quote: #{reading&.[](:error)&.humanize || 'Unavailable'}." if reading.nil? || reading[:error]
          chosen = { ticker: selected_ticker, name: profile&.dig(selected_ticker, "name") || selected_ticker,
            quote: reading&.[](:quote) }
        end
        if chosen
          selected = chosen.merge(history: chosen[:history] || capture("#{chosen[:ticker]} history") { cached(:history, chosen[:ticker]) },
            earnings: capture("#{chosen[:ticker]} earnings") { cached(:earnings, chosen[:ticker]) })
        end
      end
      return { stocks: stocks, selected: selected, errors: @errors, requests: @requests, cache_hits: @cache_hits,
        received_at: @provider_received_at || Time.current.utc }
    end
    profiles = capture("Company profiles") { cached(:profiles, @tickers) } || {}
    stocks = @tickers.map do |ticker|
      quote = capture("#{ticker} quote") { cached(:snapshot, ticker) }
      earnings = capture("#{ticker} earnings") { cached(:earnings, ticker) }
      { ticker: ticker, name: profiles.dig(ticker, "name") || earnings&.[]("company_name") || ticker,
        sector: profiles.dig(ticker, "sector"), quote: quote, earnings: earnings }
    end
    { stocks: stocks, errors: @errors, requests: @requests, cache_hits: @cache_hits,
      received_at: @provider_received_at || Time.current.utc }
  end

  def listings(query: "", offset: 0)
    unless query.is_a?(String) && query.length <= 80 && !query.match?(/[[:cntrl:]]/) &&
           offset.is_a?(Integer) && offset.between?(0, 1_000_000)
      raise EquiblesClient::EvidenceError, "invalid_listing_search"
    end
    prepare!
    cached(:listings, query: query.strip, offset: offset)
  end

  private

  def cached(operation, *arguments, **keywords)
    entry = MarketDashboardCache.fetch(@digest, operation, arguments, keywords) do
      @client.public_send(operation, *arguments, **keywords)
    end
    @cache_hits += 1 if entry[:hit]
    @provider_received_at = [@provider_received_at, entry[:fetched_at]].compact.max
    entry[:data]
  end

  def prepare!
    raise EquiblesClient::EvidenceError, "dashboard_disabled" unless self.class.enabled?
    raise EquiblesClient::EvidenceError, "missing_credentials" if @key.empty? || @key.match?(/\s/)
    raise EquiblesClient::EvidenceError, "invalid_credentials" unless @key.match?(/\Aeq_[^\s]{1,250}\z/)
    raise EquiblesClient::EvidenceError, "database_transaction_open" if ApplicationRecord.connection.transaction_open?
    @deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + DEADLINE
    @client = @client_factory.call(@key, -> { reserve! }, ->(status, headers) { observe!(status, headers) })
  end

  def reserve!
    raise EquiblesClient::EvidenceError, @stop if @stop
    if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= @deadline
      raise EquiblesClient::EvidenceError, "dashboard_deadline"
    end
    ApplicationRecord.transaction do
      Research::SourceQuota.account_key_lock!(@digest)
      connection = EquiblesConnection.find_by(quota_key_digest: @digest)
      if connection && connection.quota_observation["date"] == Time.current.utc.to_date.iso8601
        observation = connection.quota_observation
        raise EquiblesClient::EvidenceError, "source_budget_unknown" if observation["unknown"]
        if observation["blocked"] || observation["remaining"] == 0
          raise EquiblesClient::EvidenceError, "provider_quota"
        end
      end
      used = connection ? Research::SourceQuota.group_used(connection) :
        ResearchSourceUsage.where(key_digest: @digest, budget_date: Time.current.utc.to_date).sum(:requests_used)
      held = connection ? Research::SourceQuota.held(connection) : 0
      raise EquiblesClient::EvidenceError, "local_quota" if used + held >= DAILY_REQUESTS
      ResearchSourceUsage.create!(key_digest: @digest, budget_date: Time.current.utc.to_date, requests_used: 1)
    end
    @requests += 1
  end

  def observe!(status, headers)
    @stop = "provider_authentication" if [401, 403].include?(status)
    @stop = "provider_quota" if status == 429
    remaining = headers["x-ratelimit-remaining"] || headers["ratelimit-remaining"]
    @stop = "provider_quota" if remaining.to_s.match?(/\A\d+\z/) && remaining.to_i.zero?
    EquiblesConnection.where(quota_key_digest: @digest).find_each do |connection|
      Research::SourceQuota.observe_connection!(connection, status, headers,
        settings: { "quota_header_semantics" => "utc_daily_requests_remaining" })
    end
  end

  def capture(label)
    yield
  rescue EquiblesClient::EvidenceError => error
    @stop = error.message if %w[local_quota provider_quota provider_authentication dashboard_deadline transport_failure source_budget_unknown].include?(error.message)
    @errors << "#{label}: #{error.message.humanize}."
    Rails.logger.warn("market_dashboard component=#{label} code=#{error.message}")
    nil
  end
end
