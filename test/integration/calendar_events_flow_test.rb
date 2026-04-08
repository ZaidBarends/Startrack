require "test_helper"

class CalendarEventsFlowTest < ActionDispatch::IntegrationTest
  test "requires authentication for calendar events index" do
    get calendar_events_path

    assert_redirected_to sign_in_path
  end

  test "creates custom calendar event" do
    sign_in_user!

    assert_difference("CalendarEvent.count", 1) do
      post calendar_events_path,
        params: {
          calendar_event: {
            title: "Client planning",
            description: "Initial planning session",
            event_type: "custom",
            start_at: (Time.current + 1.day).iso8601,
            end_at: (Time.current + 1.day + 1.hour).iso8601,
            all_day: false,
            client_id: clients(:one).id
          }
        },
        as: :json
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "Client planning", body["title"]
    assert_equal "custom", body.dig("extendedProps", "event_type")
  end

  test "updates task-linked event and propagates schedule to task" do
    sign_in_user!

    task = tasks(:one)
    event = CalendarEvent.create!(
      account: accounts(:one),
      user: users(:one),
      client: clients(:one),
      task: task,
      title: task.title,
      description: task.description,
      event_type: "task",
      status: "scheduled",
      start_at: Time.current + 2.days,
      end_at: Time.current + 2.days + 1.hour,
      all_day: false,
      sync_status: "pending"
    )

    new_start = Time.current + 5.days
    new_end = new_start + 2.hours

    patch calendar_event_path(event),
      params: {
        calendar_event: {
          title: "Updated task event",
          start_at: new_start.iso8601,
          end_at: new_end.iso8601,
          all_day: false
        }
      },
      as: :json

    assert_response :success
    task.reload
    assert_equal new_start.to_date, task.due_date
    assert_equal new_start.to_i, task.scheduled_start_at.to_i
    assert_equal new_end.to_i, task.scheduled_end_at.to_i
    assert_equal 120, task.estimated_duration_minutes
  end

  test "archives event on destroy" do
    sign_in_user!

    event = calendar_events(:one)

    assert_no_difference("CalendarEvent.count") do
      delete calendar_event_path(event), as: :json
    end

    assert_response :no_content
    event.reload
    assert_equal "cancelled", event.status
    assert_not_nil event.archived_at
  end

  test "loads events by date range" do
    sign_in_user!

    in_range = CalendarEvent.create!(
      account: accounts(:one),
      user: users(:one),
      title: "In range",
      event_type: "custom",
      status: "scheduled",
      start_at: Time.zone.parse("2026-02-10 10:00:00"),
      end_at: Time.zone.parse("2026-02-10 11:00:00"),
      all_day: false,
      sync_status: "pending"
    )

    CalendarEvent.create!(
      account: accounts(:one),
      user: users(:one),
      title: "Out of range",
      event_type: "custom",
      status: "scheduled",
      start_at: Time.zone.parse("2026-03-20 10:00:00"),
      end_at: Time.zone.parse("2026-03-20 11:00:00"),
      all_day: false,
      sync_status: "pending"
    )

    get calendar_events_path,
      params: {
        start: "2026-02-01T00:00:00Z",
        end: "2026-02-28T23:59:59Z"
      },
      as: :json

    assert_response :success
    body = JSON.parse(response.body)
    ids = body.map { |event| event["id"] }
    assert_includes ids, in_range.id
    assert_not_includes ids, CalendarEvent.find_by(title: "Out of range").id
  end

  private

  def sign_in_user!
    post sign_in_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to dashboard_path
  end
end