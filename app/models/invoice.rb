class Invoice < ApplicationRecord
  include SameAccountAssociations

  belongs_to :account
  belongs_to :client
  belongs_to :project, optional: true
  belongs_to :recurring_invoice_schedule, optional: true
  has_many :invoice_line_items, dependent: :destroy
  accepts_nested_attributes_for :invoice_line_items, allow_destroy: true, reject_if: :all_blank

  before_validation :assign_public_token
  before_validation :normalize_monetary_values
  before_validation :recalculate_totals_from_line_items

  enum :status, {
    draft: "draft",
    sent: "sent",
    viewed: "viewed",
    paid: "paid",
    overdue: "overdue",
    cancelled: "cancelled"
  }, default: :draft

  enum :payment_status, {
    unpaid: "unpaid",
    partial: "partial",
    paid: "paid",
    failed: "failed"
  }, default: :unpaid, prefix: :payment

  validates :number, :currency, presence: true
  validates :number, uniqueness: { scope: :account_id }
  validates :public_token, presence: true, uniqueness: true
  validates :provider_checkout_id, uniqueness: true, allow_nil: true
  validates :generated_for_period, uniqueness: { scope: :recurring_invoice_schedule_id }, allow_nil: true
  validates_same_account_for :client, :project, :recurring_invoice_schedule

  def mark_sent!(recipient_email:)
    update!(
      status: :sent,
      sent_at: Time.current,
      last_sent_to: recipient_email
    )
  end

  def mark_viewed!
    return if viewed_at.present?

    update!(
      status: (sent? ? :viewed : status),
      viewed_at: Time.current
    )
  end

  private

  def assign_public_token
    self.public_token ||= SecureRandom.hex(16)
  end

  def recalculate_totals_from_line_items
    base_total = BigDecimal("0")
    tax_total = BigDecimal("0")
    discount_total = BigDecimal("0")

    invoice_line_items.reject(&:marked_for_destruction?).each do |line_item|
      quantity = line_item.quantity.to_d
      unit_price_amount = line_item.unit_price_amount.to_d
      line_base_amount = (quantity * unit_price_amount).round(2)
      line_tax_amount = (line_base_amount * line_item.tax_percent.to_d / 100).round(2)
      line_discount_amount = (line_base_amount * line_item.discount_percent.to_d / 100).round(2)

      line_item.line_total_amount = (line_base_amount + line_tax_amount - line_discount_amount).round(2)

      base_total += line_base_amount
      tax_total += line_tax_amount
      discount_total += line_discount_amount
    end

    self.subtotal_amount = base_total.round(2)
    self.tax_amount = tax_total.round(2)
    self.discount_amount = discount_total.round(2)
    self.total_amount = (base_total + tax_total - discount_total).round(2)
  end

  def normalize_monetary_values
    self.subtotal_amount = MoneyParser.parse_decimal(subtotal_amount)
    self.tax_amount = MoneyParser.parse_decimal(tax_amount)
    self.discount_amount = MoneyParser.parse_decimal(discount_amount)
    self.total_amount = MoneyParser.parse_decimal(total_amount)

    invoice_line_items.each do |line_item|
      line_item.quantity = MoneyParser.parse_decimal(line_item.quantity)
      line_item.tax_percent = MoneyParser.parse_decimal(line_item.tax_percent)
      line_item.discount_percent = MoneyParser.parse_decimal(line_item.discount_percent)
      line_item.unit_price_amount = MoneyParser.parse_decimal(line_item.unit_price_amount)
      line_item.line_total_amount = MoneyParser.parse_decimal(line_item.line_total_amount)
    end
  end
end
