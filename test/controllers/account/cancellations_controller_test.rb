require "test_helper"

class Account::CancellationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @account = accounts(:one)
    @owner = users(:one)
    sign_in_as @owner
  end

  test "owner can cancel the account" do
    assert_difference -> { Account::Cancellation.count }, 1 do
      assert_enqueued_emails 1 do
        post account_cancellation_url
      end
    end

    assert_redirected_to session_menu_path(script_name: nil)
    assert_equal "Account deleted", flash[:notice]
    assert @account.reload.cancelled?
    assert_equal @owner, @account.cancellation.initiated_by
  end

  test "cancelled account blocks further HTML and JSON access" do
    @account.cancel(initiated_by: @owner)

    get retros_path
    assert_redirected_to session_menu_path(script_name: nil)

    get retros_path, as: :json
    assert_response :forbidden
  end

  test "non-owner cannot cancel the account" do
    logout_and_sign_in_as users(:admin)

    assert_no_difference -> { Account::Cancellation.count } do
      post account_cancellation_url
    end

    assert_response :forbidden
  end

  test "cancelling an account while in single-tenant mode does nothing" do
    with_multi_tenant_mode(false) do
      assert_no_difference -> { Account::Cancellation.count } do
        post account_cancellation_url
      end

      assert_not @account.reload.cancelled?
    end
  end
end
