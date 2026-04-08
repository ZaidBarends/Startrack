require "test_helper"

class WebAdminFlowTest < ActionDispatch::IntegrationTest
  setup do
    Rack::Attack.cache.store.clear
  end

  test "requires login for web-admin dashboard" do
    get web_admin_root_path

    assert_redirected_to new_web_admin_session_path
  end

  test "owner can log in and view memberships" do
    post web_admin_session_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to web_admin_root_path
    follow_redirect!
    assert_response :success
    assert_includes response.body, "Owner Console"

    get web_admin_memberships_path
    assert_response :success
    assert_includes response.body, users(:one).email
  end

  test "web-admin login is not scoped by existing app session account" do
    post sign_in_path, params: {
      email: users(:two).email,
      password: "Password12345!"
    }

    assert_redirected_to dashboard_path

    post web_admin_session_path, params: {
      login: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to web_admin_root_path
  end

  test "member cannot access web admin" do
    member_user = User.create!(
      account: accounts(:one),
      name: "Account Member",
      email: "member-local@example.test",
      role: :member,
      status: :active,
      password: "Password12345!",
      password_confirmation: "Password12345!"
    )

    post web_admin_session_path, params: {
      email: member_user.email,
      password: "Password12345!"
    }

    assert_response :unauthorized
    assert_includes response.body, "Invalid email or password"
  end

  test "admin can access web-admin but cannot update account controls" do
    admin_user = User.create!(
      account: accounts(:one),
      name: "Account Admin",
      email: "admin-local@example.test",
      role: :admin,
      status: :active,
      password: "Password12345!",
      password_confirmation: "Password12345!"
    )

    post web_admin_session_path, params: {
      email: admin_user.email,
      password: "Password12345!"
    }

    assert_redirected_to web_admin_root_path

    get web_admin_memberships_path
    assert_response :success

    patch web_admin_account_controls_path, params: {
      account: {
        plan: "pro",
        status: "active"
      }
    }

    assert_response :forbidden
  end

  test "rate limits repeated password failures" do
    5.times do
      post web_admin_session_path, params: {
        email: users(:one).email,
        password: "WrongPassword!"
      }
      assert_response :unauthorized
    end

    post web_admin_session_path, params: {
      email: users(:one).email,
      password: "WrongPassword!"
    }

    assert_response :too_many_requests
    assert_includes response.body, "Too many password attempts"
  end

  test "owner can create resend and revoke invite" do
    sign_in_owner!

    assert_difference("User.invited.count", 1) do
      post web_admin_invites_path, params: {
        user: {
          name: "Invited Member",
          email: "invited@example.test",
          role: "member"
        }
      }
    end

    invited = User.find_by!(email: "invited@example.test")
    assert_equal "invited", invited.status

    patch resend_web_admin_invite_path(invited)
    assert_redirected_to web_admin_invites_path

    delete revoke_web_admin_invite_path(invited)
    assert_redirected_to web_admin_invites_path
    assert_equal "disabled", invited.reload.status
  end

  test "owner can update account controls" do
    sign_in_owner!

    patch web_admin_account_controls_path, params: {
      account: {
        plan: "pro",
        status: "active"
      }
    }

    assert_redirected_to web_admin_account_controls_path
    assert_equal "pro", accounts(:one).reload.plan
  end

  test "owner can view audit feed and diagnostics" do
    sign_in_owner!

    PaymentWebhookReceipt.create!(
      provider: "payfast",
      provider_event_id: "evt_diag_1",
      event_type: "invoice.paid",
      account: accounts(:one),
      payload: {},
      processed_at: Time.current
    )

    get web_admin_audit_events_path
    assert_response :success
    assert_includes response.body, "Audit Feed"

    get web_admin_diagnostics_path
    assert_response :success
    assert_includes response.body, "Diagnostics"
    assert_includes response.body, "Processed Payment Webhook Receipts"
    assert_includes response.body, "evt_diag_1"
  end

  test "owner can switch admin account context when multiple memberships exist" do
    second_account = Account.create!(name: "Extra Workspace", slug: "extra-workspace", plan: :free, status: :active)
    extra_membership = Membership.create!(user: users(:one), account: second_account, role: :owner, status: :active)

    sign_in_owner!

    patch web_admin_account_switch_path, params: { membership_id: extra_membership.id }

    assert_redirected_to web_admin_root_path
    follow_redirect!
    assert_response :success
    assert_includes response.body, "Extra Workspace"
  end

  private

  def sign_in_owner!
    post web_admin_session_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to web_admin_root_path
  end
end
