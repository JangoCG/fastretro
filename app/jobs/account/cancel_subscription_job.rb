class Account::CancelSubscriptionJob < ApplicationJob
  retry_on Stripe::APIConnectionError, Stripe::RateLimitError, Stripe::APIError, wait: :polynomially_longer, attempts: 10

  def perform(stripe_subscription_id)
    Stripe::Subscription.cancel(stripe_subscription_id)
  rescue Stripe::InvalidRequestError => error
    raise unless error.code == "resource_missing"

    Rails.logger.warn "Skipping Stripe subscription cancellation for #{stripe_subscription_id}: #{error.message}"
  end
end
