module WebAdmin
  class MembershipsController < BaseController
    def index
      @users = current_account.users.order(:email)
      @users = apply_filters(@users)
    end

    def update
      user = current_account.users.find(params[:id])
      role = params.dig(:user, :role).to_s
      status = params.dig(:user, :status).to_s

      if demoting_self_owner?(user, role)
        redirect_to web_admin_memberships_path, alert: "You cannot remove your own owner role." and return
      end

      if removing_last_active_owner?(user, role, status)
        redirect_to web_admin_memberships_path, alert: "At least one active owner is required." and return
      end

      if user.update(role: role, status: status)
        track_business_event!(
          event_type: "web_admin.membership.updated",
          entity: user,
          metadata: {
            "user_id" => user.id,
            "role" => user.role,
            "status" => user.status
          }
        )

        redirect_to web_admin_memberships_path, notice: "Membership updated."
      else
        redirect_to web_admin_memberships_path, alert: user.errors.full_messages.to_sentence
      end
    end

    private

    def apply_filters(scope)
      scope = scope.where(role: params[:role]) if params[:role].present? && User.roles.key?(params[:role])
      scope = scope.where(status: params[:status]) if params[:status].present? && User.statuses.key?(params[:status])

      if params[:q].present?
        query = "%#{params[:q].to_s.downcase.strip}%"
        scope = scope.where("LOWER(email) LIKE ? OR LOWER(name) LIKE ?", query, query)
      end

      scope
    end

    def demoting_self_owner?(user, role)
      user.id == current_web_admin_user.id && user.owner? && role.present? && role != "owner"
    end

    def removing_last_active_owner?(user, role, status)
      current_role = role.presence || user.role
      current_status = status.presence || user.status
      owner_lost = user.owner? && (current_role != "owner" || current_status != "active")
      return false unless owner_lost

      current_account.users.owner.active.where.not(id: user.id).none?
    end
  end
end
