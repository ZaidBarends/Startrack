module CalendarEvents
  class UpsertTaskSchedule < ApplicationService
    def initialize(calendar_event:)
      @calendar_event = calendar_event
    end

    def call
      return unless calendar_event.event_type == "task"
      return if calendar_event.task.blank?

      task = calendar_event.task
      task.update!(
        due_date: calendar_event.start_at.to_date,
        scheduled_start_at: calendar_event.start_at,
        scheduled_end_at: calendar_event.end_at,
        estimated_duration_minutes: duration_minutes
      )
      task
    end

    private

    attr_reader :calendar_event

    def duration_minutes
      [((calendar_event.end_at - calendar_event.start_at) / 60).round, 0].max
    end
  end
end