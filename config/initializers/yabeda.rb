# frozen_string_literal: true

return unless FastRetro.saas?

require "gvltools"
require "yabeda"
require "yabeda/rails"
require "yabeda/actioncable"
require "yabeda/activejob"
require "yabeda/gc"
require "yabeda/hot_cell"
require "yabeda/prometheus/mmap"
require "prometheus/client/support/puma"

Prometheus::Client.configuration.logger = Rails.logger
Prometheus::Client.configuration.pid_provider = Prometheus::Client::Support::Puma.method(:worker_pid_provider)

Yabeda::Rails.config.controller_name_case = :camel
Yabeda::Rails.config.ignore_actions = %w[
  Rails::HealthController#show
]

Yabeda::Rails.install!
Yabeda::ActiveJob.install!
Yabeda::HotCell.install!

Yabeda::ActionCable.configure do |config|
  config.channel_class_name = "ActionCable::Channel::Base"
end
Yabeda::ActionCable.install!

require "yabeda/solid_queue"
Yabeda::SolidQueue.install!

require "yabeda/fast_retro"
Yabeda::FastRetro.install!

require "yabeda/gvl"
Yabeda::GVL.install!

require "yabeda/active_support_cache"
Yabeda::ActiveSupportCache.install!

require "yabeda/solid_cache"
Yabeda::SolidCache.install!

require_relative "../../lib/middleware/gvl_instrumentation"
Rails.application.config.middleware.insert_before(Rack::Runtime, Middleware::GvlInstrumentation)

SolidQueue.on_start do
  Process.warmup
  Yabeda::Prometheus::Exporter.start_metrics_server!
end
