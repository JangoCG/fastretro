# Cloudflare overwrites CF-Connecting-IP on every plan. True-Client-IP is only set on
# Enterprise and otherwise passed through from the client, so it can't be trusted here.
#
# Collapse X-Forwarded-For to the single address Cloudflare vouches for before
# Rails' RemoteIp middleware runs, and drop any client-supplied Forwarded header
# (which RemoteIp would prefer, or raise IpSpoofAttackError when it disagrees).
class TrackTrueClientIp
  def initialize(app)
    @app = app
  end

  def call(env)
    if client_ip = env["HTTP_CF_CONNECTING_IP"].presence
      env["HTTP_X_FORWARDED_FOR"] = client_ip
      env.delete("HTTP_FORWARDED")
    end

    @app.call(env)
  end
end
