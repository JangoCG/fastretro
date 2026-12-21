Rails.application.configure do
  # Account is reloaded in development, which resets the flag.
  config.to_prepare do
    Account.reset_multi_tenant!
  end
end
