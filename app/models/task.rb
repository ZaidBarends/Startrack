class Task < ApplicationRecord
  include SameAccountAssociations

  belongs_to :account
  belongs_to :client, optional: true
  belongs_to :project, optional: true
  has_many :calendar_events, dependent: :nullify

  STATUSES = %w[todo in_progress done archived].freeze
  PRIORITIES = %w[low medium high urgent].freeze

  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :priority, inclusion: { in: PRIORITIES }
  validates :estimated_duration_minutes, numericality: { greater_than_or_equal_to: 0 }
  validates :client, presence: true, unless: :archived?
  validates_same_account_for :client, :project
  validate :project_matches_client
  validate :valid_schedule_window

  scope :templates, -> { where(is_template: true) }
  scope :instances, -> { where(is_template: false) }
  scope :due_between, ->(from, to) { where(due_date: from..to) }

  def archived?
    status == "archived"
  end

  private

  def project_matches_client
    return if client.blank? || project.blank?
    return if project.client_id == client_id

    errors.add(:project_id, "must belong to the selected client")
  end

  def valid_schedule_window
    return if scheduled_start_at.blank? || scheduled_end_at.blank?
    return if scheduled_end_at >= scheduled_start_at

    errors.add(:scheduled_end_at, "must be after scheduled start")
  end
end