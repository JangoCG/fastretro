require "test_helper"
require "capybara/selenium/driver_specializations/chrome_driver"

# Capybara 3.40.0 clears browser data with Storage.clearDataForOrigin(origin: "*"),
# which Chrome 158+ rejects with InvalidArgumentError ("* is not a valid URL").
# Backports teamcapybara/capybara#2868 until a Capybara release includes the fix.
module CapybaraChromeResetPatch
  def reset!
    @reset_origin = current_origin if @browser
    super
  ensure
    @reset_origin = nil
  end

  private
    def execute_cdp(cmd, params = {})
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
      if params[:storageTypes].to_s.include?("local_storage")
        ([ @reset_origin ] + app_server_origins).compact.uniq.each do |origin|
          super(cmd, { origin: origin, storageTypes: "local_storage" })
        end
      end
    end

    def app_server_origins
      port = Capybara.current_session.server&.port
      port ? [ "http://127.0.0.1:#{port}", "http://localhost:#{port}" ] : []
    end

    def current_origin
      origin = Addressable::URI.parse(current_url)&.origin
      origin if origin&.start_with?("http")
    rescue Selenium::WebDriver::Error::WebDriverError, Addressable::URI::InvalidURIError
      nil
    end
end

unless Capybara::Selenium::Driver::ChromeDriver.private_method_defined?(:clear_browser_data)
  Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetPatch)
end

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  include TrustedTypesViolationsTestHelper

  browser_options = lambda do |headless: false|
    Selenium::WebDriver::Chrome::Options.new.tap do |opts|
      opts.add_argument("--window-size=1200,800")
      opts.add_argument("--disable-extensions")
      opts.add_argument("--disable-renderer-backgrounding")
      opts.add_argument("--disable-backgrounding-occluded-windows")
      opts.add_argument("--deny-permission-prompts")
      opts.add_argument("--mute-audio")
      opts.add_argument("--enable-automation")
      opts.add_argument("--headless") if headless
    end
  end

  Capybara.register_driver :chrome_headless do |app|
    Capybara::Selenium::Driver.new(app, browser: :chrome, options: browser_options.call(headless: true))
  end

  Capybara.register_driver :chrome do |app|
    Capybara::Selenium::Driver.new(app, browser: :chrome, options: browser_options.call)
  end

  if ENV["SYSTEM_TESTS_BROWSER"]
    driven_by :chrome, screen_size: [ 1200, 1000 ]
  else
    driven_by :chrome_headless, screen_size: [ 1200, 1000 ]
  end
end
