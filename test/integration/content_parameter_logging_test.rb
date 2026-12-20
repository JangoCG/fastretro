require "test_helper"

# What people write and search for stays out of request logs.
class ContentParameterLoggingTest < ActionDispatch::IntegrationTest
  setup do
    @account = accounts(:one)
    @retro = retros(:one)
    @feedback = feedbacks(:one)
    sign_in_as identities(:one)
  end

  test "written retro names and feedback content are filtered from request logs" do
    log = capturing_log do
      post "#{account_path_prefix(@account)}/retros", params: { retro: { name: "Secret Sprint Name" } }
    end
    assert_response :redirect
    assert_equal "[FILTERED]", @controller.request.filtered_parameters.dig("retro", "name")
    assert_match(/Parameters:/, log)
    assert_no_match "Secret Sprint Name", log.lines.grep(/Started|Parameters:/).join

    log = capturing_log do
      patch retro_feedback_path(@retro, @feedback), params: { feedback: { content: "Private retro feedback" } }
    end
    assert_response :ok
    assert_equal "[FILTERED]", @controller.request.filtered_parameters.dig("feedback", "content")
    assert_match(/Parameters:/, log)
    assert_no_match "Private retro feedback", log.lines.grep(/Started|Parameters:/).join
  end

  test "content and search query parameters are filtered while keys containing q stay visible" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.env_config["action_dispatch.parameter_filter"])
    fields = %w[ q filter terms title tag_title description public_description body content name email_address timezone_name ]

    filtered = filter.filter(fields.index_with { "raw-value" }.merge("faq" => "a", "qr" => "b", "filter_id" => "d", "search" => { "q" => "c" }))

    fields.each { |field| assert_equal "[FILTERED]", filtered[field], field }
    assert_equal "a", filtered["faq"]
    assert_equal "b", filtered["qr"]
    assert_equal "d", filtered["filter_id"]
    assert_equal "[FILTERED]", filtered.dig("search", "q")
  end

  private
    def capturing_log
      log = StringIO.new
      sink = ActiveSupport::Logger.new(log, level: :debug)
      Rails.logger.broadcast_to(sink)
      yield
      log.string
    ensure
      Rails.logger.stop_broadcasting_to(sink)
    end
end
