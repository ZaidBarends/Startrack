class Expense < ApplicationRecord
  include SameAccountAssociations

  belongs_to :account
  belongs_to :project, optional: true

  before_validation :normalize_amount

  validates :description, :category, presence: true
  validates :amount, numericality: { greater_than_or_equal_to: 0 }
  validates_same_account_for :project

  private

  def normalize_amount
    self.amount = MoneyParser.parse_decimal(amount)
  end
end
