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
