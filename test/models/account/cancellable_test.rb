require "test_helper"

class Account::CancellableTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup do
    @account = accounts(:one)
    @user = users(:one)
  end

  test "cancel creates cancellation, disconnects users, and enqueues email" do
    assert_difference -> { Account::Cancellation.count }, 1 do
      assert_enqueued_with(job: ActionMailer::MailDeliveryJob) do
        assert_broadcast_on "action_cable/#{@user.to_gid_param}", type: "disconnect", reconnect: false do
          @account.cancel(initiated_by: @user)
        end
      end
    end

    assert @account.cancelled?
    assert_equal @user, @account.cancellation.initiated_by
  end

  test "cancel enqueues Stripe subscription cancellation in SaaS mode" do
    original = FastRetro.saas?
    FastRetro.stubs(:saas?).returns(true)
    @account.create_subscription!(
      stripe_customer_id: "cus_test_cancel",
      stripe_subscription_id: "sub_test_cancel",
      plan_key: "monthly_v1",
      status: "active"
    )

    assert_enqueued_with(job: Account::CancelSubscriptionJob, args: [ "sub_test_cancel" ]) do
      @account.cancel(initiated_by: @user)
    end
  ensure
    FastRetro.unstub(:saas?)
    assert_equal original, FastRetro.saas?
  end

  test "cancel does nothing if already cancelled" do
    @account.cancel(initiated_by: @user)

    assert_no_changes -> { @account.cancellation.reload.created_at } do
      @account.cancel(initiated_by: @user)
    end
  end

  test "cancel does nothing when in single-tenant mode" do
    Account.stubs(:accepting_signups?).returns(false)

    assert_no_difference -> { Account::Cancellation.count } do
      @account.cancel(initiated_by: @user)
    end

    assert_not @account.cancelled?
  end

  test "reactivate removes cancellation" do
    @account.cancel(initiated_by: @user)
    assert @account.cancelled?

    @account.reactivate
    @account.reload

    assert_not @account.cancelled?
    assert_nil @account.cancellation
  end

  test "reactivate does nothing if not cancelled" do
    assert_not @account.cancelled?

    assert_nothing_raised do
      @account.reactivate
    end

    assert_not @account.cancelled?
  end

  test "active scope excludes cancelled accounts" do
    other = accounts(:two)
    initial_count = Account.active.count

    @account.cancel(initiated_by: @user)

    assert_equal initial_count - 1, Account.active.count
    assert_not_includes Account.active, @account
    assert_includes Account.active, other
  end
end
