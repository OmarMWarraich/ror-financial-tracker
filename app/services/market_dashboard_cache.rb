class MarketDashboardCache
  STORE = ActiveSupport::Cache::MemoryStore.new(size: 32.megabytes)
  LOCK = Mutex.new
  QUOTE_TTL = 15.minutes
  REFERENCE_TTL = 24.hours

  def self.fetch(provider_digest, operation, arguments, keywords)
    key = cache_key(provider_digest, operation, arguments, keywords)
    ttl = %i[snapshot snapshots].include?(operation) ? QUOTE_TTL : REFERENCE_TTL
    batch = %i[profiles snapshots].include?(operation)
    entry = lookup(key, provider_digest, operation, arguments, keywords, batch)
    return entry.merge(hit: true) if entry
    LOCK.synchronize do
      entry = lookup(key, provider_digest, operation, arguments, keywords, batch)
      return entry.merge(hit: true) if entry
      data = yield
      entry = { data: data, fetched_at: Time.current.utc, expires_at: Time.current.utc + ttl }
      cacheable = data.present?
      if %i[profiles snapshots].include?(operation)
        cacheable &&= data.keys.sort == arguments.first.sort
      end
      cacheable &&= data.values.all? { |reading| reading[:quote] && reading[:error].nil? } if operation == :snapshots
      if cacheable
        STORE.write(key, entry, expires_in: ttl)
        if batch && arguments.first.size > 1
          data.each do |ticker, value|
            STORE.write(cache_key(provider_digest, operation, [[ticker]], keywords),
              entry.merge(data: { ticker => value }), expires_in: ttl)
          end
        end
      end
      entry.merge(hit: false)
    end
  end

  def self.lookup(key, provider_digest, operation, arguments, keywords, batch)
    entry = STORE.read(key)
    return entry if entry || !batch || arguments.first.size <= 1

    parts = arguments.first.map { |ticker| STORE.read(cache_key(provider_digest, operation, [[ticker]], keywords)) || return }
    entry = { data: parts.reduce({}) { |data, part| data.merge(part[:data]) },
      fetched_at: parts.map { |part| part[:fetched_at] }.max,
      expires_at: parts.map { |part| part[:expires_at] }.min }
    remaining = entry[:expires_at] - Time.current
    return unless remaining.positive?
    STORE.write(key, entry, expires_in: remaining)
    entry
  end
  private_class_method :lookup

  def self.cache_key(provider_digest, operation, arguments, keywords)
    fingerprint = Digest::SHA256.hexdigest(JSON.generate([arguments, keywords]))
    "market-dashboard:v1:#{Rails.env}:#{provider_digest}:#{operation}:#{fingerprint}"
  end
  private_class_method :cache_key
end
