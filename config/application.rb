require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

require_relative "../lib/action_pack/railtie"
require_relative "../lib/fastretro"
require_relative "../lib/fastretro/cell"

module Fastretro
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Active Record copies these filters when it loads, before our framework extensions.
    config.filter_parameters += [
      *%i[ passw email secret token _key crypt salt certificate otp ssn cvv cvc signature ],
      /(?:\A|\.)code\z/i,
      /(?:\A|\.)url\z/
    ]

    # What people write and search for stays out of request logs.
    config.filter_parameters += [
      /(?:\A|[.\[])q\]?(?:\[\])?\z/,
      /(?:\A|[.\[])filter\]?(?:\[\])?\z/,
      :terms, :title, :description, :body, :content, :name, :email_address, :timezone_name
    ]

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    #
    # rails_ext/ is excluded because it contains patches to Rails internals that
    # don't follow autoload naming conventions. These files are manually required
    # via config/initializers/extensions.rb instead.
    # FastRetro uses a different spelling from the application's Fastretro namespace.
    # Its configuration modules are required explicitly above.
    config.autoload_lib(ignore: %w[assets tasks rails_ext yabeda middleware fastretro])

    # Enable debug mode for Rails event logging so we get SQL query logs.
    # This was made necessary by the change in https://github.com/rails/rails/pull/55900
    config.after_initialize do
      Rails.event.debug_mode = true
    end

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    config.i18n.available_locales = [ :en, :de ]
    config.i18n.default_locale = :en
    config.i18n.fallbacks = true

    config.action_pack.passkey.draw_routes = false
    config.action_pack.passkey.challenge_url = -> { my_passkey_challenge_path(script_name: "") }

    config.mission_control.jobs.http_basic_auth_enabled = false

    initializer "fastretro.hotcell", before: "active_storage.configs" do |app|
      FastRetro::Cell.register!
      HotCell.diagnostics_controller_parent = "AdminController"
      app.config.active_storage.merge! FastRetro::Cell.active_storage_configuration
    end

    config.after_initialize do
      HotCell.describe_cells
    end
  end
end
