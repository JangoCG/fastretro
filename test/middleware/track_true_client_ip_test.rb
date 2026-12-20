require "test_helper"
require_relative "../../lib/middleware/track_true_client_ip"

class TrackTrueClientIpTest < ActiveSupport::TestCase
  test "copies True-Client-IP to X-Forwarded-For and strips Forwarded" do
    captured = call_middleware(
      "HTTP_TRUE_CLIENT_IP" => "203.0.113.10",
      "HTTP_CF_CONNECTING_IP" => "198.51.100.20",
      "HTTP_X_FORWARDED_FOR" => "192.0.2.1, 192.0.2.2",
      "HTTP_FORWARDED" => "for=192.0.2.99"
    )

    assert_equal "203.0.113.10", captured["HTTP_X_FORWARDED_FOR"]
    assert_not captured.key?("HTTP_FORWARDED")
  end

  test "falls back to CF-Connecting-IP when True-Client-IP is absent" do
    captured = call_middleware(
      "HTTP_CF_CONNECTING_IP" => "198.51.100.20",
      "HTTP_X_FORWARDED_FOR" => "192.0.2.1",
      "HTTP_FORWARDED" => "for=192.0.2.99"
    )

    assert_equal "198.51.100.20", captured["HTTP_X_FORWARDED_FOR"]
    assert_not captured.key?("HTTP_FORWARDED")
  end

  test "passes headers through untouched when neither Cloudflare header is present" do
    captured = call_middleware(
      "HTTP_X_FORWARDED_FOR" => "192.0.2.1",
      "HTTP_FORWARDED" => "for=192.0.2.99"
    )

    assert_equal "192.0.2.1", captured["HTTP_X_FORWARDED_FOR"]
    assert_equal "for=192.0.2.99", captured["HTTP_FORWARDED"]
  end

  private
    def call_middleware(env)
      captured = nil
      app = ->(received) { captured = received; [ 200, {}, [ "ok" ] ] }
      TrackTrueClientIp.new(app).call(env.dup)
      captured
    end
end
