require "test_helper"

class BusinessEventTest < ActiveSupport::TestCase
  test "is valid with required attributes" do
    event = BusinessEvent.new(
      account: accounts(:one),
      event_type: "invoice.created",
      occurred_at: Time.current,
      metadata: { "source" => "test" }
    )

    assert event.valid?
  end

  test "requires event_type" do
    event = BusinessEvent.new(account: accounts(:one), occurred_at: Time.current)

    assert_not event.valid?
    assert_includes event.errors[:event_type], "can't be blank"
  end

  test "requires occurred_at" do
    event = BusinessEvent.new(account: accounts(:one), event_type: "invoice.created")

    assert_not event.valid?
    assert_includes event.errors[:occurred_at], "can't be blank"
  end
end