module WebAdmin
  class AccountSwitchesController < BaseController
    def update
      membership = current_web_admin_user.memberships.active.find_by(id: params[:membership_id])

      if membership.present?
        session[:current_membership_id] = membership.id
        track_business_event!(
          event_type: "web_admin.account_switched",
          entity: membership.account,
          metadata: {
            "membership_id" => membership.id,
            "account_id" => membership.account_id
          }
        )

        redirect_to web_admin_root_path, notice: "Admin account context switched."
      else
        redirect_to web_admin_root_path, alert: "Unable to switch account context."
      end
    end
  end
end
