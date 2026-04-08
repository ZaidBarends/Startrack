module WebAdmin
  class AuditEventsController < BaseController
    def index
      @events = current_account.business_events.recent
      @events = @events.where(event_type: params[:event_type]) if params[:event_type].present?
      @events = @events.where(entity_type: params[:entity_type]) if params[:entity_type].present?

      if params[:from].present?
        @events = @events.where("occurred_at >= ?", Time.zone.parse(params[:from]).beginning_of_day)
      end

      if params[:to].present?
        @events = @events.where("occurred_at <= ?", Time.zone.parse(params[:to]).end_of_day)
      end

      @events = @events.limit(200)
    end
  end
end
