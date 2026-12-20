require "test_helper"

class Admin::MissionControlTest < ActionDispatch::IntegrationTest
  test "staff can access mission control jobs" do
    sign_in_as :staff

    untenanted do
      get "/admin/jobs"
    end

    assert_response :success
  end

  test "non-staff cannot access mission control jobs" do
    sign_in_as :one

    untenanted do
      get "/admin/jobs"
    end

    assert_response :forbidden
  end

  test "unauthenticated users cannot access mission control jobs" do
    untenanted do
      get "/admin/jobs"
    end

    assert_redirected_to root_url(script_name: nil)
  end
end
