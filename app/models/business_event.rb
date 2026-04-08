class BusinessEvent < ApplicationRecord
  belongs_to :account
  belongs_to :entity, polymorphic: true, optional: true

  validates :event_type, :occurred_at, presence: true

  scope :recent, -> { order(occurred_at: :desc, created_at: :desc) }
end