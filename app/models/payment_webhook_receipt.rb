class PaymentWebhookReceipt < ApplicationRecord
  belongs_to :account, optional: true

  validates :provider, :provider_event_id, :event_type, :processed_at, presence: true
  validates :provider_event_id, uniqueness: { scope: :provider }

  scope :recent, -> { order(created_at: :desc) }
end