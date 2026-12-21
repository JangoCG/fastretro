require "test_helper"

class Account::CancelSubscriptionJobTest < ActiveJob::TestCase
  test "cancels the Stripe subscription" do
    Stripe::Subscription.expects(:cancel).with("sub_123")

    Account::CancelSubscriptionJob.perform_now("sub_123")
  end

  test "ignores already-canceled or missing Stripe subscriptions" do
    Stripe::Subscription.expects(:cancel).with("sub_missing").raises(Stripe::InvalidRequestError.new("No such subscription", "id", code: "resource_missing"))

    assert_nothing_raised do
      Account::CancelSubscriptionJob.perform_now("sub_missing")
    end
  end

  test "retries when Stripe is temporarily unavailable" do
    [ Stripe::APIConnectionError, Stripe::RateLimitError, Stripe::APIError ].each do |error|
      Stripe::Subscription.stubs(:cancel).raises(error.new("Try again"))

      assert_enqueued_with(job: Account::CancelSubscriptionJob, args: [ "sub_123" ]) do
        Account::CancelSubscriptionJob.perform_now("sub_123")
      end
    end
  end

  test "surfaces other Stripe errors so the customer isn't billed silently" do
    Stripe::Subscription.expects(:cancel).with("sub_123").raises(Stripe::InvalidRequestError.new("Invalid request", "id"))

    assert_raises Stripe::InvalidRequestError do
      Account::CancelSubscriptionJob.perform_now("sub_123")
    end
  end
end
