require "test_helper"

class ProjectTest < ActiveSupport::TestCase
  test "requires title" do
    project = Project.new(account: accounts(:one), client: clients(:one), status: "active", hourly_rate: 10)

    assert_not project.valid?
    assert_includes project.errors[:title], "can't be blank"
  end

  test "hourly rate must be non-negative" do
    project = projects(:one)
    project.hourly_rate = -1

    assert_not project.valid?
    assert_includes project.errors[:hourly_rate], "must be greater than or equal to 0"
  end

  test "status must be allowed" do
    project = projects(:one)
    project.status = "unknown"

    assert_not project.valid?
    assert_includes project.errors[:status], "is not included in the list"
  end

  test "client must belong to same account" do
    project = Project.new(
      account: accounts(:one),
      client: clients(:two),
      title: "Cross Account Project",
      status: "active",
      hourly_rate: 100
    )

    assert_not project.valid?
    assert_includes project.errors[:client], "must belong to the same account"
  end
end
