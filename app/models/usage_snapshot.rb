class UsageSnapshot < ApplicationRecord
  belongs_to :account

  validates :period_start, presence: true
  validates :period_start, uniqueness: { scope: :account_id }
end