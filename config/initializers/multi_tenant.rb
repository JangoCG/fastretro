Rails.application.configure do
  config.after_initialize do
    Account.multi_tenant = ENV["MULTI_TENANT"] == "true" ||
      File.exist?(Rails.root.join("tmp/multi_tenant.txt")) ||
      config.x.multi_tenant.enabled == true
  end
end
