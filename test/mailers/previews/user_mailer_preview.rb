# Preview all emails at http://localhost:3000/rails/mailers/user_mailer
class UserMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/user_mailer/email_change_confirmation
  def email_change_confirmation
    user = User.active.first || User.new(name: "Preview User", identity: Identity.new(email_address: "oldemail@example.com"))
    Current.account = user.account if user.account

    UserMailer.email_change_confirmation(
      user: user,
      from: user.identity.email_address,
      to: "newemail@example.com"
    )
  end
end
