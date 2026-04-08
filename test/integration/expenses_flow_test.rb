require "test_helper"
require "csv"

class ExpensesFlowTest < ActionDispatch::IntegrationTest
  test "lists expenses" do
    get expenses_path

    assert_response :success
    assert_includes response.body, expenses(:one).description
  end

  test "creates updates and deletes expense" do
    sign_in_admin!

    assert_difference("Expense.count", 1) do
      post expenses_path, params: {
        expense: {
          project_id: projects(:one).id,
          vendor: "Test Vendor",
          description: "Cloud hosting",
          category: "hosting",
          amount: 15000,
          incurred_on: Date.current,
          tax_deductible: true
        }
      }
    end

    expense = Expense.order(:id).last
    assert_redirected_to expense_path(expense)

    patch expense_path(expense), params: {
      expense: { amount: 18000, tax_deductible: false }
    }
    assert_redirected_to expense_path(expense)
    expense.reload
    assert_equal 18000, expense.amount
    assert_not expense.tax_deductible

    assert_difference("Expense.count", -1) do
      delete expense_path(expense)
    end
    assert_redirected_to expenses_path
  end

  test "exports expenses csv" do
    sign_in_admin!

    get export_expenses_path(format: :csv)

    assert_response :success
    assert_equal "text/csv; charset=utf-8", response.media_type + "; charset=" + response.charset

    rows = CSV.parse(response.body, headers: true)
    assert_includes rows.headers, "Description"
    assert rows.any? { |row| row["Description"] == expenses(:one).description }
  end

  private

  def sign_in_admin!
    Rack::Attack.cache.store.clear

    post web_admin_session_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to web_admin_root_path
  end
end
