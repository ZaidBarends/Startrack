class Project < ApplicationRecord
  include SameAccountAssociations

  belongs_to :account
  belongs_to :client
  has_many :invoices, dependent: :restrict_with_error
  has_many :contracts, dependent: :nullify
  has_many :expenses, dependent: :nullify
  has_many :tasks, dependent: :nullify

  before_validation :normalize_monetary_values

  STATUSES = %w[active on_hold completed cancelled].freeze

  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :hourly_rate, numericality: { greater_than_or_equal_to: 0 }
  validates :budget_amount, numericality: { greater_than_or_equal_to: 0 }
  validates_same_account_for :client

  private

  def normalize_monetary_values
    self.hourly_rate = MoneyParser.parse_decimal(hourly_rate)
    self.budget_amount = MoneyParser.parse_decimal(budget_amount)
  end
end
