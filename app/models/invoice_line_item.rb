class InvoiceLineItem < ApplicationRecord
  belongs_to :invoice

  before_validation :normalize_monetary_values

  validates :description, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validates :unit_price_amount, :line_total_amount, numericality: { greater_than_or_equal_to: 0 }

  private

  def normalize_monetary_values
    self.unit_price_amount = MoneyParser.parse_decimal(unit_price_amount)
    self.line_total_amount = MoneyParser.parse_decimal(line_total_amount)
  end
end
