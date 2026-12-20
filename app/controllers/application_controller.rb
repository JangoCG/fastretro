class ApplicationController < ActionController::Base
  include Authentication
  include Authorization
  include BlockSearchEngineIndexing
  include CurrentRequest, CurrentTimezone
  include RequestForgeryProtection
  include TurboFlash, ViewTransitions

  before_action :set_log_context

  # Bump to retire every cached fragment and every browser's cached page at once. It expires
  # all fragment caches together, so expect a cold-cache load at rollout.
  #
  # v2: rich text sanitized under crass 1.0.7 could keep style declarations smuggled behind a
  # bad url (GHSA-pq4g-8rxf-4g29), and its fragments are keyed by record, not by the gem.
  # v3: rich text sanitized under loofah 2.25.2 and nokogiri 1.19.4 could keep a live url()
  # spelled with CSS escapes (GHSA-m3x9-938q-5767), javascript: and data:text/html URIs spelled
  # with character references (GHSA-p9wj-w8xq-vjx6, GHSA-jcff-cj73-4w4f), and unescaped < and >
  # in attribute values (GHSA-h6v6-rg66-fqj4).
  RENDERING_VERSION = "v3"

  fragment_cache_key RENDERING_VERSION
  etag { RENDERING_VERSION }
  stale_when_importmap_changes
  allow_browser versions: :modern

  private
    def set_log_context
      if Current.identity.present?
        logger.push_tags("identity:#{Current.identity.id}")
      end

      if Current.account.present?
        logger.push_tags("account:#{Current.account.external_account_id}")
      end
    end
end
