require "test_helper"

class Actions::PublishesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @retro = retros(:one)
    @action = @retro.actions.create!(user: users(:one), status: :drafted, content: "Write the runbook")
  end

  test "create" do
    sign_in_as users(:one)

    assert_changes -> { @action.reload.published? }, from: false, to: true do
      post retro_action_publish_path(@retro, @action), params: { content: "Write the on-call runbook" }
    end

    assert_redirected_to @retro
    assert_equal "Write the on-call runbook", @action.content.to_plain_text
  end

  test "create for someone else's action" do
    sign_in_as users(:two)

    assert_no_changes -> { @action.reload.published? }, from: false do
      post retro_action_publish_path(@retro, @action), params: { content: "Not what the author wrote" }
    end

    assert_response :not_found
    assert_equal "Write the runbook", @action.content.to_plain_text
  end
end
