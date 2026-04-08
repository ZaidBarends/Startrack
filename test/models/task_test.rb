require "test_helper"

class TaskTest < ActiveSupport::TestCase
  test "requires title" do
    task = Task.new(account: accounts(:one), client: clients(:one), status: "todo", priority: "medium")

    assert_not task.valid?
    assert_includes task.errors[:title], "can't be blank"
  end

  test "status must be from supported values" do
    task = Task.new(
      account: accounts(:one),
      client: clients(:one),
      title: "Bad status",
      status: "random",
      priority: "medium"
    )

    assert_not task.valid?
    assert_includes task.errors[:status], "is not included in the list"
  end

  test "template scope returns only templates" do
    assert_equal [tasks(:template_one)], Task.templates
  end
end