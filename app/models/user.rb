class User < ApplicationRecord
  belongs_to :account
  has_many :memberships, dependent: :destroy
  has_many :membership_accounts, through: :memberships, source: :account
  has_many :calendar_events, dependent: :nullify
  has_one :google_calendar_connection, dependent: :nullify
  has_secure_password

  enum :role, { owner: 0, admin: 1, member: 2 }, default: :owner
  enum :status, { active: 0, invited: 1, disabled: 2 }, default: :active

  DEFAULT_DASHBOARD_PREFERENCES = {
    visible_widgets: ["at_risk", "kpi_trends", "financial", "usage"],
    widget_order: ["soft_limits", "at_risk", "kpi_trends", "financial", "usage"]
  }.freeze

  store_accessor :dashboard_preferences, :visible_widgets, :widget_order

  before_validation :normalize_email
  after_commit :sync_primary_membership!, on: [:create, :update]

  validates :name, :email, presence: true
  validates :email, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :password, length: { minimum: 8 }, allow_nil: true

  def role_for(account)
    memberships.find_by(account_id: account.id)&.role
  end

  def owner_for?(account)
    role_for(account) == "owner"
  end

  def widget_visible?(widget_key)
    visible = get_dashboard_preferences[:visible_widgets]
    visible.include?(widget_key)
  end

  def get_dashboard_preferences
    prefs = dashboard_preferences || {}
    @dashboard_preferences_cache ||= {
      visible_widgets: prefs["visible_widgets"] || DEFAULT_DASHBOARD_PREFERENCES[:visible_widgets],
      widget_order: prefs["widget_order"] || DEFAULT_DASHBOARD_PREFERENCES[:widget_order]
    }
  end

  def reset_dashboard_preferences
    self.dashboard_preferences = DEFAULT_DASHBOARD_PREFERENCES
    @dashboard_preferences_cache = nil
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def sync_primary_membership!
    membership = memberships.find_or_initialize_by(account_id: account_id)
    membership.role = role
    membership.status = status
    membership.save! if membership.new_record? || membership.changed?
  end
end
