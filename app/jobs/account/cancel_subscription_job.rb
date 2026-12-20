class Account::CancelSubscriptionJob < ApplicationJob
  def perform(stripe_subscription_id)
    Stripe::Subscription.cancel(stripe_subscription_id)
  rescue Stripe::InvalidRequestError => error
    raise unless error.code == "resource_missing"

    Rails.logger.warn "Skipping Stripe subscription cancellation for #{stripe_subscription_id}: #{error.message}"
  end
end
