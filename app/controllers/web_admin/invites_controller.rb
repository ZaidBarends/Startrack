module WebAdmin
  class InvitesController < BaseController
    def index
      @invited_users = current_account.users.invited.order(created_at: :desc)
      @new_user = current_account.users.new(role: :member, status: :invited)
    end

    def create
      generated_password = SecureRandom.base58(24)
      user = current_account.users.new(invite_params)
      user.status = :invited
      user.password = generated_password
      user.password_confirmation = generated_password

      if user.save
        track_business_event!(
          event_type: "web_admin.invite.created",
          entity: user,
          metadata: {
            "email" => user.email,
            "role" => user.role
          }
        )

        redirect_to web_admin_invites_path, notice: "Invite created."
      else
        @invited_users = current_account.users.invited.order(created_at: :desc)
        @new_user = user
        render :index, status: :unprocessable_entity
      end
    end

    def resend
      user = current_account.users.invited.find(params[:id])

      track_business_event!(
        event_type: "web_admin.invite.resent",
        entity: user,
        metadata: { "email" => user.email }
      )

      redirect_to web_admin_invites_path, notice: "Invite resend recorded."
    end

    def revoke
      user = current_account.users.invited.find(params[:id])
      user.update!(status: :disabled)

      track_business_event!(
        event_type: "web_admin.invite.revoked",
        entity: user,
        metadata: { "email" => user.email }
      )

      redirect_to web_admin_invites_path, notice: "Invite revoked."
    end

    private

    def invite_params
      params.require(:user).permit(:name, :email, :role)
    end
  end
end
