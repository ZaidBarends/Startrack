module SoftLimitWarnings
  extend ActiveSupport::Concern

  private

  def apply_soft_limit_warning!(resource_key)
    return unless FeatureFlags.enabled?(:soft_limit_nudges)

    result = Limits::UsageTracker.call(account: current_account, resource_key: resource_key)
    return unless result[:over_limit]

    warning = "Soft limit reached for #{result[:overage][:label]} (#{result[:usage]}/#{result[:limit]}). You can continue, but consider upgrading your plan."
    flash[:alert] = [flash[:alert], warning].compact.join(" ")
  end
end