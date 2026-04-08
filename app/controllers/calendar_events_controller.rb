class CalendarEventsController < ApplicationController
  before_action :require_user_authentication!
  before_action :ensure_calendar_feature_enabled!
  before_action :set_calendar_event, only: [:update, :destroy]

  def index
    range_start = parse_datetime(params[:start]) || Time.current.beginning_of_month
    range_end = parse_datetime(params[:end]) || Time.current.end_of_month

    @calendar_events = current_account.calendar_events.active
      .includes(:task, :client)
      .in_range(range_start, range_end)
      .order(:start_at)

    render json: @calendar_events.map { |event| serialize_event(event) }
  end

  def create
    @calendar_event = current_account.calendar_events.new(calendar_event_params)
    @calendar_event.user = current_user

    if @calendar_event.save
      CalendarEvents::UpsertTaskSchedule.call(calendar_event: @calendar_event)
      CalendarEvents::SyncWithGoogle.call(calendar_event: @calendar_event, action: :create)
      render json: serialize_event(@calendar_event), status: :created
    else
      render json: { errors: @calendar_event.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    if @calendar_event.update(calendar_event_params)
      CalendarEvents::UpsertTaskSchedule.call(calendar_event: @calendar_event)
      CalendarEvents::SyncWithGoogle.call(calendar_event: @calendar_event, action: :update)
      render json: serialize_event(@calendar_event)
    else
      render json: { errors: @calendar_event.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @calendar_event.update!(status: "cancelled", archived_at: Time.current)
    CalendarEvents::SyncWithGoogle.call(calendar_event: @calendar_event, action: :delete)
    head :no_content
  end

  private

  def set_calendar_event
    @calendar_event = current_account.calendar_events.find(params[:id])
  end

  def calendar_event_params
    params.expect(calendar_event: [
      :task_id,
      :client_id,
      :title,
      :description,
      :event_type,
      :start_at,
      :end_at,
      :all_day
    ])
  end

  def parse_datetime(value)
    return nil if value.blank?

    Time.zone.parse(value)
  rescue ArgumentError
    nil
  end

  def serialize_event(event)
    {
      id: event.id,
      title: event.title,
      start: event.start_at.iso8601,
      end: event.end_at.iso8601,
      allDay: event.all_day,
      extendedProps: {
        event_type: event.event_type,
        status: event.status,
        description: event.description,
        task_id: event.task_id,
        client_id: event.client_id,
        sync_status: event.sync_status,
        sync_error: event.sync_error
      }
    }
  end

  def ensure_calendar_feature_enabled!
    return if feature_enabled?(:calendar)

    head :forbidden
  end
end