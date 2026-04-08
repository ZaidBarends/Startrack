require "csv"

class ExpensesController < ApplicationController
  before_action :set_expense, only: [:show, :edit, :update, :destroy]
  before_action :require_admin_role!, only: [:export, :create, :update, :destroy]

  def index
    @expenses = current_account.expenses.includes(:project).order(incurred_on: :desc)
  end

  def export
    expenses = current_account.expenses.includes(:project).order(incurred_on: :desc)
    csv_data = CSV.generate(headers: true) do |csv|
      csv << [
        "Description",
        "Vendor",
        "Project",
        "Category",
        "Amount",
        "Incurred On",
        "Tax Deductible"
      ]

      expenses.each do |expense|
        csv << [
          expense.description,
          expense.vendor,
          expense.project&.title,
          expense.category,
          expense.amount,
          expense.incurred_on,
          expense.tax_deductible
        ]
      end
    end

    send_data csv_data,
      type: "text/csv; charset=utf-8",
      filename: "expenses-#{Date.current}.csv"
  end

  def show
  end

  def new
    @expense = current_account.expenses.new(incurred_on: Date.current)
  end

  def create
    @expense = current_account.expenses.new(expense_params)

    if @expense.save
      track_business_event!(
        event_type: "expense.created",
        entity: @expense,
        metadata: {
          category: @expense.category,
          amount: @expense.amount,
          incurred_on: @expense.incurred_on
        }
      )
      redirect_to @expense, notice: "Expense created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @expense.update(expense_params)
      track_business_event!(
        event_type: "expense.updated",
        entity: @expense,
        metadata: {
          category: @expense.category,
          amount: @expense.amount,
          incurred_on: @expense.incurred_on
        }
      )
      redirect_to @expense, notice: "Expense updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    deleted_expense_id = @expense.id
    deleted_expense_description = @expense.description

    @expense.destroy
    track_business_event!(
      event_type: "expense.deleted",
      metadata: {
        expense_id: deleted_expense_id,
        description: deleted_expense_description
      }
    )
    redirect_to expenses_path, notice: "Expense deleted successfully."
  end

  private

  def require_admin_role!
    authorize_role!(minimum_role: :admin, area: "expenses")
  end

  def set_expense
    @expense = current_account.expenses.find(params[:id])
  end

  def expense_params
    params.expect(expense: [:project_id, :vendor, :description, :category, :amount, :incurred_on, :tax_deductible])
  end
end
