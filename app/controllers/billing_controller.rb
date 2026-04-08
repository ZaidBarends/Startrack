class BillingController < ApplicationController
  before_action :require_user_authentication!
  before_action :require_admin_role!

  def show
    @account = current_account
    limits_policy = Limits::Policy.new(account: @account)
    @usage_metrics = limits_policy.usage
    @soft_limit_warnings = limits_policy.overages
  end

  private

  def require_admin_role!
    authorize_role!(minimum_role: :admin, area: "billing")
  end
end