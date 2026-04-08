require "application_system_test_case"

class CalendarFlowTest < ApplicationSystemTestCase
  test "user creates a calendar event from date click modal" do
    sign_in_user!
    visit calendar_path

    assert_selector ".fc-daygrid-day", wait: 10
    first(".fc-daygrid-day").click

    assert_selector "[data-calendar-target='modal']:not(.hidden)", wait: 10
    within "[data-calendar-target='modal']" do
      find("input[name='title']").set("System Test Event")
      find("input[name='start_at']").set("2026-02-20T10:00")
      find("input[name='end_at']").set("2026-02-20T11:00")
      find("textarea[name='description']").set("Created from system test")
      click_button "Save"
    end

    assert_selector "[data-calendar-target='modal'].hidden", wait: 10
    assert CalendarEvent.exists?(account: accounts(:one), title: "System Test Event")
  end

  test "user edits and archives an event from modal" do
    sign_in_user!
    visit calendar_path

    assert_selector ".fc-event", text: calendar_events(:one).title, wait: 10
    find(".fc-event", text: calendar_events(:one).title).click

    assert_selector "[data-calendar-target='modal']:not(.hidden)", wait: 10

    within "[data-calendar-target='modal']" do
      find("input[name='title']").set("Proposal review updated")
      click_button "Save"
    end

    assert_selector "[data-calendar-target='modal'].hidden", wait: 10
    assert_equal "Proposal review updated", calendar_events(:one).reload.title

    find(".fc-event", text: "Proposal review updated").click
    assert_selector "[data-calendar-target='modal']:not(.hidden)", wait: 10

    within "[data-calendar-target='modal']" do
      click_button "Delete"
    end

    assert_selector "[data-calendar-target='modal'].hidden", wait: 10
    assert_equal "cancelled", calendar_events(:one).reload.status
    assert_not_nil calendar_events(:one).archived_at
  end

  private

  def sign_in_user!
    visit sign_in_path
    fill_in "Email", with: users(:one).email
    fill_in "Password", with: "Password12345!"
    click_button "Sign In"

    assert_current_path dashboard_path, wait: 10
  end
end