require "test_helper"

class ExpenseTest < ActiveSupport::TestCase
  test "requires description" do
    expense = Expense.new(account: accounts(:one), amount: 100)

    assert_not expense.valid?
    assert_includes expense.errors[:description], "can't be blank"
  end

  test "amount must be non-negative" do
    expense = expenses(:one)
    expense.amount = -1

    assert_not expense.valid?
    assert_includes expense.errors[:amount], "must be greater than or equal to 0"
  end

  test "project must belong to same account" do
    expense = Expense.new(
      account: accounts(:one),
      project: projects(:two),
      description: "Cross Account Expense",
      category: "other",
      amount: 500
    )

    assert_not expense.valid?
    assert_includes expense.errors[:project], "must belong to the same account"
  end
end
