class Membership < ApplicationRecord
  belongs_to :user
  belongs_to :account

  enum :role, { owner: 0, admin: 1, member: 2 }, default: :member
  enum :status, { active: 0, invited: 1, disabled: 2 }, default: :active

  validates :user_id, uniqueness: { scope: :account_id }
  validates :role, :status, presence: true
end