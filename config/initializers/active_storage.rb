ActiveSupport.on_load(:active_storage_blob) do
  belongs_to :account, default: -> { Current.account }, optional: true

  ActiveStorage::DiskController.after_action only: :show do
    expires_in 5.minutes, public: true
  end
end

ActiveSupport.on_load(:action_text_content) do
  ActiveSupport.on_load(:active_storage_blob) do
    def to_rich_text_attributes(*)
      super.merge url: Rails.application.routes.url_helpers.polymorphic_url(self, only_path: true, script_name: Current.account&.slug)
    end
  end
end

ActiveSupport.on_load(:active_storage_attachment) do
  validate :blob_account_matches_record, on: :create

  private
    def blob_account_matches_record
      if record&.try(:account).present? && blob&.account_id != record.account.id
        errors.add(:blob_id, "blob account must match record account")
      end
    end
end

module ActiveStorageControllerExtensions
  extend ActiveSupport::Concern

  included do
    before_action do
      # Add script_name so that Disk Service will generate correct URLs for uploads
      ActiveStorage::Current.url_options = {
        protocol: request.protocol,
        host: request.host,
        port: request.port,
        script_name: request.script_name
      }
    end
  end
end

module ActiveStorageDirectUploadsControllerExtensions
  extend ActiveSupport::Concern

  included do
    include Authentication
    include Authorization
    include RequestForgeryProtection
  end
end

Rails.application.config.to_prepare do
  ActiveStorage::BaseController.include ActiveStorageControllerExtensions
  ActiveStorage::DirectUploadsController.include ActiveStorageDirectUploadsControllerExtensions
end
