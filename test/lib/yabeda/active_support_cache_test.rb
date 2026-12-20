require "test_helper"
require "yabeda"
require "yabeda/active_support_cache"

class Yabeda::ActiveSupportCacheTest < ActiveSupport::TestCase
  test "requests_and_hits counts read hits and misses" do
    assert_equal [ 1, 1 ], Yabeda::ActiveSupportCache.requests_and_hits("read", hit: true)
    assert_equal [ 1, 0 ], Yabeda::ActiveSupportCache.requests_and_hits("read", hit: false)
  end

  test "requests_and_hits counts read_multi keys and hits" do
    assert_equal [ 3, 2 ], Yabeda::ActiveSupportCache.requests_and_hits("read_multi", key: %w[a b c], hits: %w[a b])
    assert_equal [ 0, 0 ], Yabeda::ActiveSupportCache.requests_and_hits("read_multi", {})
  end

  test "requests_and_hits returns zeros for write operations" do
    assert_equal [ 0, 0 ], Yabeda::ActiveSupportCache.requests_and_hits("write", {})
  end
end
