module WebAdmin
  class DashboardController < BaseController
    def index
      @account = current_account
      @memberships = current_web_admin_user.memberships.active.includes(:account)
      @members_count = @account.users.count
      @owner_count = @account.users.owner.active.count
      @active_count = @account.users.active.count
      @recent_events = @account.business_events.recent.limit(10)
    end
  end
end
