require "test_helper"

class LegacyRedirectsTest < ActionDispatch::IntegrationTest
  test "legacy retro create url redirects to retros new" do
    untenanted do
      get "/retro/create"
      assert_redirected_to "/retros/new"
    end
  end

  test "favicon path redirects to icon image" do
    untenanted do
      get "/favicon.ico"
      assert_redirected_to "/icon.png"
    end
  end
end
