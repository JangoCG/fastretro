# Sentry's breadcrumbs and spans read SQL from the sql.active_record notification, whose payload the
# prepended subscriber in lib/rails_ext/active_record_sql_redaction.rb has already redacted. The
# breadcrumb and span filters here are a backstop for SQL that reaches Sentry some other way: a
# consumer that reads it outside the notification payload, or a Rails or Sentry upgrade that changes
# which subscriber runs first. before_send covers exception messages, which the notification never
# carries.
#
# A join code, a publication key or a signed id can also travel in a request's path
# (config/routes.rb declares them with filter_path_parameters), and Sentry reports the request's URL,
# its Referer and, before routing names it, a transaction named by the path, all as sent.
module SentrySqlRedaction
  extend self

  def install(config)
    config.before_breadcrumb = method(:before_breadcrumb)
    config.before_send = method(:before_send)
    config.before_send_transaction = method(:before_send_transaction)
  end

  def before_breadcrumb(breadcrumb, _hint)
    breadcrumb.tap do
      if breadcrumb.data.is_a?(Hash) && breadcrumb.data.key?(:sql)
        breadcrumb.data[:sql] = ActiveRecordSqlRedaction.redact(breadcrumb.data[:sql])
      end
    end
  end

  # Database errors on redacted tables are filtered where Active Record translates them; this catches
  # one that reached Sentry another way.
  def before_send(event, _hint)
    event.tap do
      event.exception&.values&.each do |value|
        value.value = ActiveRecordSqlRedaction::FILTERED_ERROR if ActiveRecordSqlRedaction.mentions_redacted_table?(value.value)
      end

      filter_request_paths(event)
    end
  end

  def before_send_transaction(event, _hint)
    event.tap do
      event.spans&.each do |span|
        span[:description] = ActiveRecordSqlRedaction.redact(span[:description]) if span[:op].to_s.start_with?("db")
      end

      filter_request_paths(event)
    end
  end

  private
    def filter_request_paths(event)
      if event.respond_to?(:request) && event.request
        event.request.url = filter_query_of(CredentialPathFilter.filter_url(event.request.url)) if event.request.url
        event.request.headers["Referer"] = filter_query_of(CredentialPathFilter.filter_url(event.request.headers["Referer"])) if event.request.headers&.[]("Referer")
      end

      if event.respond_to?(:transaction) && event.transaction.to_s.start_with?("/")
        event.transaction = CredentialPathFilter.filter_path(event.transaction)
      end
    end

    def filter_query_of(url)
      before_fragment, fragment_separator, fragment = url.partition("#")
      location, query_separator, query = before_fragment.partition("?")
      return url if query.empty?

      parameter_filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
      filtered_query = URI.decode_www_form(query).map do |key, value|
        filtered_value = parameter_filter.filter(key => value)[key]
        if filtered_value == "[FILTERED]"
          "#{URI.encode_www_form_component(key)}=[FILTERED]"
        else
          URI.encode_www_form([ [ key, filtered_value ] ])
        end
      end.join("&")

      "#{location}#{query_separator}#{filtered_query}#{fragment_separator}#{fragment}"
    rescue ArgumentError
      url
    end
end
