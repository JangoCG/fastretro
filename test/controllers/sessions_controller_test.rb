require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  include ActionCable::TestHelper

  test "root offers signup while the instance accepts new accounts" do
    untenanted do
      with_multi_tenant_mode(true) do
        get root_path
        assert_response :success
        assert_select "a[href=?]", new_signup_path
      end

      with_multi_tenant_mode(false) do
        get root_path
        assert_select "form[action=?]", session_path
        assert_select "a[href=?]", new_signup_path, count: 0
      end
    end
  end

  test "root sends signed-in users to their account menu" do
    sign_in_as :admin
    untenanted do
      get root_path
      assert_redirected_to session_menu_url(script_name: nil)
    end
  end

  test "account root sends signed-in users to their retros" do
    sign_in_as :admin
    get root_path
    assert_redirected_to retros_url
  end

  test "new" do
    untenanted do
      get new_session_path
    end

    assert_response :success
  end

  test "new redirects authenticated users" do
    sign_in_as :admin

    untenanted do
      get new_session_path
      assert_redirected_to session_menu_url(script_name: nil)
    end
  end

  test "create" do
    identity = identities(:admin)

    untenanted do
      assert_difference -> { MagicLink.count }, 1 do
        post session_path, params: { email_address: identity.email_address }
      end

      assert_redirected_to session_magic_link_path
      assert_nil flash[:magic_link_code]
    end
  end

  test "create for a new user" do
    untenanted do
      assert_difference -> { MagicLink.count }, +1 do
        assert_difference -> { Identity.count }, +1 do
          post session_path,
            params: { email_address: "nonexistent-#{SecureRandom.hex(6)}@example.com" }
        end
      end

      assert_redirected_to session_magic_link_path
      assert MagicLink.last.for_sign_up?
    end
  end

  test "create with invalid email address" do
    without_action_dispatch_exception_handling do
      untenanted do
        assert_no_difference -> { Identity.count } do
          post session_path, params: { email_address: "not-a-valid-email" }
        end

        assert_redirected_to new_session_path
      end
    end
  end

  test "create with unknown email and signups closed uses fake magic link flow" do
    with_multi_tenant_mode(false) do
      # With multi_tenant off and accounts existing, accepting_signups? returns false
      untenanted do
        assert_no_difference -> { MagicLink.count } do
          assert_no_difference -> { Identity.count } do
            post session_path, params: { email_address: "unknown-#{SecureRandom.hex(6)}@example.com" }
          end
        end

        assert_redirected_to session_magic_link_path
        assert cookies[:pending_authentication_token].present?,
          "Fake flow should set pending token cookie (same as real flow)"
      end
    end
  end

  test "create sets pending authentication token cookie" do
    identity = identities(:admin)

    untenanted do
      post session_path, params: { email_address: identity.email_address }

      assert_redirected_to session_magic_link_path
      assert cookies[:pending_authentication_token].present?,
        "Should set pending authentication token cookie"
    end
  end

  test "destroy" do
    sign_in_as :admin
    other_membership = accounts(:two).users.create!(name: "Other membership", identity: identities(:admin))

    untenanted do
      assert_broadcast_on "action_cable/#{users(:admin).to_gid_param}", type: "disconnect", reconnect: true do
        assert_broadcast_on "action_cable/#{other_membership.to_gid_param}", type: "disconnect", reconnect: true do
          delete session_path
        end
      end

      assert_redirected_to root_path
      assert_not cookies[:session_token].present?
    end
  end
end
