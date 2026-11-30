require "test_helper"

class Feedbacks::PublishesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @retro = retros(:one)
    @feedback = feedbacks(:draft)
  end

  test "create" do
    sign_in_as users(:one)

    assert_changes -> { @feedback.reload.published? }, from: false, to: true do
      post retro_feedback_publish_path(@retro, @feedback), params: { content: "Shipping went smoothly" }
    end

    assert_redirected_to @retro
    assert_equal "Shipping went smoothly", @feedback.content.to_plain_text
  end

  test "create for someone else's feedback" do
    sign_in_as users(:two)

    assert_no_changes -> { @feedback.reload.published? }, from: false do
      post retro_feedback_publish_path(@retro, @feedback), params: { content: "Not what the author wrote" }
    end

    assert_response :not_found
    assert_predicate @feedback.content, :blank?
  end
end
