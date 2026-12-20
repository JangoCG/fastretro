require "test_helper"
require "base64"

class Account::IncineratableTest < ActiveSupport::TestCase
  PNG_BYTES = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=").freeze

  setup do
    @account = accounts(:one)
    @user = users(:one)
  end

  test "incinerate destroys account" do
    assert_difference -> { Account.count }, -1 do
      @account.incinerate
    end

    assert_not Account.exists?(@account.id)
  end

  test "due_for_incineration finds cancellations older than grace period" do
    @account.cancel(initiated_by: @user)

    @account.cancellation.update!(created_at: 31.days.ago)
    assert_equal [ @account ], Account.due_for_incineration

    @account.cancellation.update!(created_at: 29.days.ago)
    assert_empty Account.due_for_incineration
  end

  test "incinerate destroys all associated records without foreign key errors" do
    account = Account.create!(external_account_id: 9_876_543, name: "Doomed Team")
    owner = account.users.create!(name: "Doomed Owner", identity: identities(:other), role: :owner, verified_at: Time.current)
    member = account.users.create!(name: "Doomed Member", identity: identities(:staff), role: :member, verified_at: Time.current)

    account.create_subscription!(
      stripe_customer_id: "cus_doomed",
      stripe_subscription_id: "sub_doomed",
      plan_key: "monthly_v1",
      status: "active"
    )
    account.create_billing_waiver!
    account.create_jira_integration!(
      site_url: "https://doomed.atlassian.net",
      email: "owner@example.com",
      api_token: "token",
      project_key: "RET"
    )

    retro = account.retros.create!(name: "Doomed Retro", phase: :voting)
    owner_participant = retro.participants.create!(user: owner, role: :admin)
    retro.participants.create!(user: member, role: :participant)

    group = retro.feedback_groups.create!(name: "Group")
    feedback = Current.with_account(account) do
      blob = ActiveStorage::Blob.create_and_upload!(
        io: StringIO.new(PNG_BYTES),
        filename: "evidence.png",
        content_type: "image/png",
        identify: false
      )
      retro.feedbacks.create!(
        user: owner,
        category: "went_well",
        feedback_group: group,
        status: :published,
        content: ActionText::Attachment.from_attachable(blob).to_html
      )
    end
    action = retro.actions.create!(user: member, status: :published, content: "Follow up")
    Vote.create!(retro_participant: owner_participant, voteable: feedback)

    account.cancel(initiated_by: owner)

    assert_nothing_raised do
      account.incinerate
    end

    assert_not Account.exists?(account.id)
    assert_not User.exists?(owner.id)
    assert_not Retro.exists?(retro.id)
    assert_not Feedback.exists?(feedback.id)
    assert_not FeedbackGroup.exists?(group.id)
    assert_not Action.exists?(action.id)
    assert_empty Account::Cancellation.where(account_id: account.id)
    assert_empty Account::JoinCode.where(account_id: account.id)
    assert_empty Account::Subscription.where(account_id: account.id)
    assert_empty Account::BillingWaiver.where(account_id: account.id)
    assert_empty Account::JiraIntegration.where(account_id: account.id)
  end
end
