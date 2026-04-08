module Tasks
  class SyncCalendarEvent < ApplicationService
    def initialize(task:)
      @task = task
    end

    def call
      if task.archived? || task.is_template?
        archive_task_events
        return
      end

      event = task.calendar_events.find_or_initialize_by(event_type: "task")
      event.assign_attributes(
        account: task.account,
        user: nil,
        client: task.client,
        title: task.title,
        description: task.description,
        status: "scheduled",
        start_at: start_time,
        end_at: end_time,
        all_day: task.scheduled_start_at.blank?
      )
      event.save!

      CalendarEvents::SyncWithGoogle.call(calendar_event: event, action: event.previous_changes.key?("id") ? :create : :update)
      event
    end

    private

    attr_reader :task

    def start_time
      return task.scheduled_start_at if task.scheduled_start_at.present?
      return task.due_date.beginning_of_day if task.due_date.present?

      Time.current.beginning_of_hour
    end

    def end_time
      return task.scheduled_end_at if task.scheduled_end_at.present?

      start_time + duration_minutes.minutes
    end

    def duration_minutes
      task.estimated_duration_minutes.positive? ? task.estimated_duration_minutes : 60
    end

    def archive_task_events
      task.calendar_events.where(event_type: "task", status: "scheduled").find_each do |event|
        event.update!(status: "archived", archived_at: Time.current)
        CalendarEvents::SyncWithGoogle.call(calendar_event: event, action: :delete)
      end
    end
  end
end