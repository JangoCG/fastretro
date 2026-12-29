require_relative "20251218130547_create_account_subscriptions"
require_relative "20251218130607_create_account_billing_waivers"
require_relative "20251218130624_add_next_amount_due_in_cents_to_account_subscriptions"

class RemoveHostedBilling < ActiveRecord::Migration[8.2]
  def change
    reversible do |dir|
      dir.up do
        if select_value("SELECT 1 FROM account_subscriptions LIMIT 1") || select_value("SELECT 1 FROM account_billing_waivers LIMIT 1")
          raise "Billing records found. Archive them before migrating this instance to self-hosting."
        end
      end
    end

    revert AddNextAmountDueInCentsToAccountSubscriptions
    revert CreateAccountBillingWaivers
    revert CreateAccountSubscriptions
    remove_column :accounts, :retros_count, :integer, default: 0, null: false
  end
end
