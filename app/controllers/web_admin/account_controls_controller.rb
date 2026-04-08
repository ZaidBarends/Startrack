module WebAdmin
  class AccountControlsController < BaseController
    require_web_admin_role :owner

    def show
      @account = current_account
    end

    def update
      @account = current_account
      previous = @account.slice(:plan, :status)

      if @account.update(account_params)
        track_business_event!(
          event_type: "web_admin.account.updated",
          entity: @account,
          metadata: {
            "before" => previous,
            "after" => @account.slice(:plan, :status)
          }
        )

        redirect_to web_admin_account_controls_path, notice: "Account controls updated."
      else
        render :show, status: :unprocessable_entity
      end
    end

    private

    def account_params
      params.require(:account).permit(:plan, :status)
    end
  end
end
