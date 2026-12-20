module Account::MultiTenantable
  extend ActiveSupport::Concern

  included do
    cattr_accessor :multi_tenant, default: false
  end

  class_methods do
    def multi_tenant?
      multi_tenant
    end

    def reset_multi_tenant!
      self.multi_tenant = ENV["MULTI_TENANT"] == "true" ||
        File.exist?(Rails.root.join("tmp/multi_tenant.txt")) ||
        Rails.application.config.x.multi_tenant.enabled == true
    end

    def accepting_signups?
      multi_tenant || Account.none?
    end
  end
end
