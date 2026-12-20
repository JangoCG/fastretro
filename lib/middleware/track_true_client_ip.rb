# Cloudflare sets CF-Connecting-IP on all plans and optionally True-Client-IP.
# Collapse X-Forwarded-For to the single address Cloudflare vouches for before
# Rails' RemoteIp middleware runs, and drop any client-supplied Forwarded header
# (which RemoteIp would prefer, or raise IpSpoofAttackError when it disagrees).
class TrackTrueClientIp
  def initialize(app)
    @app = app
  end

  def call(env)
    client_ip = env["HTTP_TRUE_CLIENT_IP"].presence || env["HTTP_CF_CONNECTING_IP"].presence

    if client_ip
      env["HTTP_X_FORWARDED_FOR"] = client_ip
      env.delete("HTTP_FORWARDED")
    end

    @app.call(env)
  end
end
