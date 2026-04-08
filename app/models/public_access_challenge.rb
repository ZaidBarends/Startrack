class PublicAccessChallenge < ApplicationRecord
  belongs_to :account
  belongs_to :challengeable, polymorphic: true

  validates :recipient_email, :code_digest, :last_sent_at, :expires_at, presence: true

  scope :active, -> { where(consumed_at: nil).where("expires_at > ?", Time.current) }
  scope :recent_first, -> { order(created_at: :desc) }
end
