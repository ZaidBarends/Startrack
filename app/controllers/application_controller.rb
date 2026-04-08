class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
  include BusinessEventTracking
  include SoftLimitWarnings
  helper_method :current_user, :current_membership, :current_account, :feature_enabled?, :current_web_admin_user, :web_admin_signed_in?

  private

  def current_user
    return @current_user if defined?(@current_user)

    user_id = session[:user_id] || session[:web_admin_user_id]
    @current_user = user_id.present? ? User.find_by(id: user_id) : nil
  end

  def current_membership
    return @current_membership if defined?(@current_membership)
    return @current_membership = nil if current_user.blank?

    membership = current_user.memberships.find_by(id: session[:current_membership_id])
    membership ||= current_user.memberships.active.order(created_at: :asc).first

    if membership.present? && session[:current_membership_id] != membership.id
      session[:current_membership_id] = membership.id
    end

    @current_membership = membership
  end

  def current_account
    return current_membership.account if current_membership.present?

    @current_account ||= Account.find_or_create_by!(slug: "default") do |account|
      account.name = "Default Workspace"
      account.plan = :free
      account.status = :active
    end
  end

  def feature_enabled?(key)
    FeatureFlags.enabled?(key)
  end

  def require_user_authentication!
    return if current_user.present?

    redirect_to sign_in_path, alert: "Please sign in to continue."
  end

  def current_web_admin_user
    return @current_web_admin_user if defined?(@current_web_admin_user)

    user_id = session[:web_admin_user_id]
    @current_web_admin_user = user_id.present? ? User.find_by(id: user_id) : nil
  end

  def web_admin_signed_in?
    current_web_admin_user.present?
  end

  def authorize_role!(minimum_role:, area:)
    return if Authorization::Policy.allows_role?(membership: current_membership, minimum_role: minimum_role)

    track_business_event!(
      event_type: "security.authorization.denied",
      entity: current_user,
      metadata: {
        "area" => area,
        "required_role" => minimum_role,
        "membership_role" => current_membership&.role,
        "path" => request.path,
        "method" => request.request_method
      }
    )

    render plain: "Forbidden", status: :forbidden
  end
end
