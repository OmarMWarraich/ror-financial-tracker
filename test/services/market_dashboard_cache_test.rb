require "test_helper"

class MarketDashboardCacheTest < ActiveSupport::TestCase
  setup do
    MarketDashboardCache::STORE.clear
  end

  teardown do
    MarketDashboardCache::STORE.clear
  end

  test "reference data expires at twenty four hours and provider keys remain isolated" do
    calls = 0
    fetch = ->(digest) { MarketDashboardCache.fetch(digest, :earnings, ["ZULU"], {}) { calls += 1; { points: [] } } }
    travel_to Time.current do
      assert_not fetch.call("first")[:hit]
      assert fetch.call("first")[:hit]
      assert_not fetch.call("second")[:hit]
      travel 23.hours + 59.minutes
      assert fetch.call("first")[:hit]
      travel 2.minutes
      assert_not fetch.call("first")[:hit]
      assert_equal 3, calls
    end
  end

  test "failed and partial responses are not cached as successful data" do
    2.times do
      assert_raises(EquiblesClient::EvidenceError) do
        MarketDashboardCache.fetch("first", :earnings, ["ZULU"], {}) { raise EquiblesClient::EvidenceError, "provider_quota" }
      end
      entry = MarketDashboardCache.fetch("first", :snapshots, [%w[ALPHA ZULU]], {}) do
        { "ALPHA" => { quote: { price: "12" }, error: nil }, "ZULU" => { quote: nil, error: "stale_quote" } }
      end
      assert_not entry[:hit]
    end
  end

  test "direct and assembled hits finish while an unrelated provider miss is blocked" do
    started = Queue.new
    release = Queue.new
    MarketDashboardCache.fetch("first", :profiles, [%w[ALPHA ZULU]], {}) { { "ALPHA" => {}, "ZULU" => {} } }
    cold = Thread.new do
      MarketDashboardCache.fetch("first", :history, ["OTHER"], {}) do
        started << true
        release.pop
        { points: [] }
      end
    end
    assert started.pop(timeout: 2)
    warm = Thread.new do
      [%w[ALPHA], %w[ZULU ALPHA]].map do |symbols|
        MarketDashboardCache.fetch("first", :profiles, [symbols], {}) { flunk "unexpected dispatch" }[:hit]
      end
    end
    assert warm.join(2), "cache hits waited on provider work"
    assert_equal [true, true], warm.value
  ensure
    release << true
    cold&.value
    warm&.value
  end

  test "concurrent cold cache requests populate a single entry" do
    calls = 0
    results = 4.times.map do
      Thread.new do
        MarketDashboardCache.fetch("first", :history, ["ZULU"], {}) do
          calls += 1
          sleep 0.01
          { points: [] }
        end
      end
    end.map(&:value)
    assert_equal 1, calls
    assert_equal 3, results.count { |result| result[:hit] }
  end
end
