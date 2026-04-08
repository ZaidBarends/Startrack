class GoogleCalendarConnection < ApplicationRecord
  include SameAccountAssociations

  belongs_to :account
  belongs_to :user, optional: true

  encrypts :access_token
  encrypts :refresh_token

  validates :calendar_id, presence: true
  validates_same_account_for :user

  scope :sync_enabled, -> { where(sync_enabled: true) }
  scope :expiring_soon, -> { where("expires_at IS NOT NULL AND expires_at <= ?", 15.minutes.from_now) }

  def token_expired?
    expires_at.present? && expires_at <= Time.current
  end

  def disable_sync!(message)
    update!(sync_enabled: false, last_sync_error: message)
  end
end