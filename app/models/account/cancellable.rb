module Account::Cancellable
  extend ActiveSupport::Concern

  included do
    has_one :cancellation, class_name: "Account::Cancellation", dependent: :destroy
  end

  def cancel(initiated_by: Current.user)
    with_lock do
      if cancellable? && active?
        create_cancellation!(initiated_by: initiated_by)

        users.find_each(&:close_remote_connections)
        AccountMailer.cancellation(cancellation).deliver_later
      end
    end
  end

  def reactivate
    with_lock do
      cancellation.destroy if cancelled?
    end
  end

  def cancelled?
    cancellation.present?
  end

  def cancellable?
    Account.accepting_signups?
  end
end
