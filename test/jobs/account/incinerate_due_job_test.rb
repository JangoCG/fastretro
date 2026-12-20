require "test_helper"

class Account::IncinerateDueJobTest < ActiveJob::TestCase
  test "incinerates due accounts and leaves recent cancellations alone" do
    due_account = accounts(:one)
    recent_account = accounts(:two)

    due_account.cancel(initiated_by: users(:one))
    due_account.cancellation.update!(created_at: 31.days.ago)

    recent_account.cancel(initiated_by: users(:other_account_owner))
    recent_account.cancellation.update!(created_at: 10.days.ago)

    Current.without_account do
      Account::IncinerateDueJob.perform_now
    end

    assert_not Account.exists?(due_account.id)
    assert Account.exists?(recent_account.id)
  end
end
