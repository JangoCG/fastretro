require "test_helper"
require "yabeda"
require "yabeda/solid_cache"

class Yabeda::SolidCacheTest < ActiveSupport::TestCase
  setup do
    Yabeda.reset!
    Yabeda::SolidCache.install!
    Yabeda.configure!
  end

  teardown do
    Yabeda.reset!
  end

  test "collect_stats is a no-op when Rails.cache is not SolidCache::Store" do
    Yabeda::SolidCache.expects(:enrichment_from_cache_stats).never

    Yabeda::SolidCache.collect_stats
  end

  test "collect_stats records enrichment and oldest entry age per shard" do
    store = mock
    store.stubs(:is_a?).with(::SolidCache::Store).returns(true)
    store.stubs(:stats).returns(
      connection_stats: {
        primary: { max_age: 600, oldest_age: 120, entries: 50, max_entries: 1000 }
      }
    )

    old_cache = ::Rails.cache
    ::Rails.cache = store
    Yabeda::SolidCache.stubs(:oldest_ages_per_shard).returns("primary" => 2.0)

    Yabeda::SolidCache.collect_stats

    tags = { shard: "primary" }
    assert_equal 600, Yabeda.fast_retro.solid_cache_max_age_seconds.get(tags)
    assert_equal 2 * Yabeda::SolidCache::SECONDS_PER_DAY, Yabeda.fast_retro.solid_cache_oldest_age_seconds.get(tags)
    assert_equal 50, Yabeda.fast_retro.solid_cache_entries_total.get(tags)
    assert_equal 1000, Yabeda.fast_retro.solid_cache_max_entries.get(tags)
  ensure
    ::Rails.cache = old_cache
  end
end
