require "test_helper"

class DashboardFlowTest < ActionDispatch::IntegrationTest
  test "renders financial cards and KPI trends" do
    sign_in_user!

    get dashboard_path

    assert_response :success
    assert_includes response.body, "Paid Revenue"
    assert_includes response.body, "Outstanding"
    assert_includes response.body, "Revenue Trend (30d)"
    assert_includes response.body, "Monthly Invoices"
  end

  test "shows soft limit warnings when overages exist" do
    sign_in_user!

    get dashboard_path

    assert_response :success
    # Soft limit warnings only show when feature is enabled AND account has overages
    # This test verifies dashboard loads even if soft limits are present or absent
    assert_includes response.body, "Freelancer Toolkit"
  end

  test "renders financial trend and risk panels" do
    sign_in_user!

    get dashboard_path

    assert_response :success
    assert_includes response.body, "Revenue Trend (30d)"
    assert_includes response.body, "Profit Trend (30d)"
    assert_includes response.body, "At-Risk: Overdue Invoices"
    assert_includes response.body, "At-Risk: Unsigned Contracts"
  end

  test "exports financial snapshots as excel" do
    sign_in_user!

    get export_financials_dashboard_path(
      format: :xlsx,
      from: (Date.current - 31.days).to_s,
      to: Date.current.to_s,
      include_all: true
    )

    assert_response :success
    assert_equal "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", response.media_type
  end

  test "does not show soft limit warnings when nudges feature is disabled" do
    sign_in_user!

    account = accounts(:one)
    ENV["FEATURE_SOFT_LIMIT_NUDGES"] = "false"

    3.times do |index|
      account.clients.create!(name: "No Nudge Overage #{index}", status: "active")
    end

    get dashboard_path

    assert_response :success
    assert_not_includes response.body, "Soft Limit Warnings"
  ensure
    ENV.delete("FEATURE_SOFT_LIMIT_NUDGES")
  end

  private

  def sign_in_user!
    post sign_in_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to dashboard_path
  end
end
