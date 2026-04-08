class DailyKpiSnapshot < ApplicationRecord
  belongs_to :account

  validates :snapshot_on, presence: true, uniqueness: { scope: :account_id }
end