class RecurringInvoiceSchedule < ApplicationRecord
  belongs_to :account
  belongs_to :source_invoice, class_name: "Invoice"
  has_many :generated_invoices, class_name: "Invoice", dependent: :nullify

  enum :frequency, {
    weekly: "weekly",
    monthly: "monthly"
  }, default: :monthly

  enum :status, {
    active: "active",
    paused: "paused",
    ended: "ended"
  }, default: :active

  validates :name, :next_run_on, :frequency, :status, presence: true
  validates :interval_count, :payment_terms_days, numericality: { greater_than: 0 }
  validate :source_invoice_belongs_to_account

  scope :due, ->(date = Date.current) { active.where("next_run_on <= ?", date) }

  def advance_next_run!
    self.next_run_on = case frequency
    when "weekly"
      next_run_on + interval_count.weeks
    else
      next_run_on >> interval_count
    end

    self.status = :ended if ends_on.present? && next_run_on > ends_on
  end

  private

  def source_invoice_belongs_to_account
    return if source_invoice.blank?
    return if source_invoice.account_id == account_id

    errors.add(:source_invoice_id, "must belong to the same account")
  end
end