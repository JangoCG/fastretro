if FastRetro.saas? || ENV["TRUST_CLOUDFLARE_CLIENT_IP"] == "true"
  require_relative "../../lib/middleware/track_true_client_ip"
  Rails.application.config.middleware.insert_before ActionDispatch::RemoteIp, TrackTrueClientIp
end
