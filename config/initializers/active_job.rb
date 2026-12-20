# frozen_string_literal: true

ActiveSupport.on_load(:active_job) do
  self.enqueue_after_transaction_commit = true
  include JobMemory
end

Rails.application.config.after_initialize do
  ActionMailer::MailDeliveryJob.prepend AccountTenanted
  Turbo::Streams::ActionBroadcastJob.prepend AccountTenanted
  Turbo::Streams::BroadcastJob.prepend AccountTenanted
  Turbo::Streams::BroadcastStreamJob.prepend AccountTenanted
end
