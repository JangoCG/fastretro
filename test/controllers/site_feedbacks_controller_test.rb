require "test_helper"

class SiteFeedbacksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @original_address = ENV["SITE_FEEDBACK_EMAIL"]
    ENV["SITE_FEEDBACK_EMAIL"] = "feedback@example.org"
  end

  teardown do
    ENV["SITE_FEEDBACK_EMAIL"] = @original_address
  end

  test "unconfigured instances accept no site feedback" do
    ENV.delete("SITE_FEEDBACK_EMAIL")
    untenanted do
      get new_site_feedback_path
      assert_response :not_found

      assert_no_enqueued_emails do
        post site_feedback_path, params: { message: "Hello", email: "one@example.org" }
      end
      assert_response :not_found
    end
  end

  test "unauthenticated user can access feedback form" do
    untenanted do
      get new_site_feedback_path
    end

    assert_response :success
    assert_in_body "Send us Feedback"
  end

  test "authenticated user can access feedback form" do
    sign_in_as :one

    untenanted do
      get new_site_feedback_path
    end

    assert_response :success
    assert_in_body "Send us Feedback"
  end

  test "unauthenticated user must provide email" do
    untenanted do
      post site_feedback_path, params: { message: "Great app!", name: "Test User" }
    end

    assert_response :unprocessable_entity
    assert_in_body "Please enter your email address"
  end

  test "unauthenticated user can submit feedback to the configured address" do
    assert_emails 1 do
      untenanted do
        post site_feedback_path, params: {
          message: "Great app!",
          name: "Test User",
          email: "test@example.com"
        }
      end
    end

    assert_equal [ "feedback@example.org" ], ActionMailer::Base.deliveries.last.to
    assert_redirected_to new_site_feedback_url(script_name: nil)
    assert_equal "Thanks for your feedback! We'll get back to you soon.", flash[:notice]
  end

  test "authenticated user can submit feedback without providing email" do
    sign_in_as :one

    assert_enqueued_emails 1 do
      untenanted do
        post site_feedback_path, params: { message: "Love this app!" }
      end
    end

    assert_redirected_to new_site_feedback_url(script_name: nil)
    assert_equal "Thanks for your feedback! We'll get back to you soon.", flash[:notice]
  end

  test "empty message shows error" do
    sign_in_as :one

    untenanted do
      post site_feedback_path, params: { message: "" }
    end

    assert_response :unprocessable_entity
    assert_in_body "Please enter a message"
  end
end
