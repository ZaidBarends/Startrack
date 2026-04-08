class CalendarEvent < ApplicationRecord
  include SameAccountAssociations

  belongs_to :account
  belongs_to :user, optional: true
  belongs_to :client, optional: true
  belongs_to :task, optional: true

  EVENT_TYPES = %w[custom task].freeze
  STATUSES = %w[scheduled cancelled archived].freeze
  SYNC_STATUSES = %w[pending synced failed disabled].freeze

  validates :title, :start_at, :end_at, presence: true
  validates :event_type, inclusion: { in: EVENT_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :sync_status, inclusion: { in: SYNC_STATUSES }
  validates_same_account_for :task, :client
  validate :task_required_for_task_event
  validate :valid_time_window
  validate :user_in_same_account

  scope :active, -> { where(status: "scheduled") }
  scope :in_range, ->(range_start, range_end) do
    where("start_at <= ? AND end_at >= ?", range_end, range_start)
  end
  scope :sync_failed_due_for_retry, -> do
    where(sync_status: "failed").where("next_sync_retry_at IS NULL OR next_sync_retry_at <= ?", Time.current)
  end

  def mark_sync_success!
    update!(
      sync_status: "synced",
      sync_error: nil,
      sync_attempts_count: 0,
      next_sync_retry_at: nil,
      last_synced_at: Time.current
    )
  end

  def mark_sync_failure!(error_message)
    attempts = sync_attempts_count.to_i + 1

    update!(
      sync_status: "failed",
      sync_error: error_message,
      sync_attempts_count: attempts,
      next_sync_retry_at: Time.current + [attempts * 5, 60].min.minutes
    )
  end

  private

  def task_required_for_task_event
    return unless event_type == "task"
    return if task.present?

    errors.add(:task_id, "is required for task events")
  end

  def valid_time_window
    return if start_at.blank? || end_at.blank?
    return if end_at >= start_at

    errors.add(:end_at, "must be after start time")
  end

  def user_in_same_account
    return if user.blank? || account_id.blank?
    return if user.account_id == account_id

    errors.add(:user_id, "must belong to the same account")
  end
end