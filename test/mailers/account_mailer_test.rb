require "test_helper"

class AccountMailerTest < ActionMailer::TestCase
  test "cancellation email" do
    account = accounts(:one)
    account.cancel(initiated_by: users(:one))

    email = AccountMailer.cancellation(account.cancellation)

    assert_equal [ users(:one).identity.email_address ], email.to
    assert_equal "Your Fast Retro account was cancelled", email.subject
    assert_includes email.html_part.body.to_s, account.name
    assert_includes email.text_part.body.to_s, account.name
    assert_includes email.text_part.body.to_s, "30 days"
  end
end
