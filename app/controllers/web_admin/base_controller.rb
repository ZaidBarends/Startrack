module WebAdmin
  class BaseController < ApplicationController
    before_action :require_web_admin_authentication!
    before_action :authorize_web_admin_role!

    class_attribute :minimum_web_admin_role, default: :admin

    def self.require_web_admin_role(role)
      self.minimum_web_admin_role = role
    end

    private

    def require_web_admin_authentication!
      return if web_admin_signed_in?

      redirect_to new_web_admin_session_path, alert: "Please sign in to Web Admin."
    end

    def authorize_web_admin_role!
      return if Authorization::Policy.allows_role?(membership: current_membership, minimum_role: self.class.minimum_web_admin_role)

      track_business_event!(
        event_type: "security.authorization.denied",
        entity: current_web_admin_user,
        metadata: {
          "area" => "web_admin",
          "required_role" => self.class.minimum_web_admin_role,
          "membership_role" => current_membership&.role,
          "path" => request.path,
          "method" => request.request_method
        }
      )

      render plain: "Forbidden", status: :forbidden
    end
  end
end
