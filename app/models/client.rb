class Client < ApplicationRecord
  belongs_to :account
  has_many :projects, dependent: :restrict_with_error
  has_many :invoices, dependent: :restrict_with_error
  has_many :contracts, dependent: :restrict_with_error
  has_many :tasks, dependent: :nullify
  has_many :calendar_events, dependent: :nullify

  before_destroy :archive_tasks_and_events

  STATUSES = %w[active inactive archived].freeze

  validates :name, presence: true
  validates :status, inclusion: { in: STATUSES }

  private

  def archive_tasks_and_events
    tasks.update_all(status: "archived", archived_at: Time.current, client_id: nil, updated_at: Time.current)
    calendar_events.update_all(status: "archived", archived_at: Time.current, client_id: nil, updated_at: Time.current)
  end
end
