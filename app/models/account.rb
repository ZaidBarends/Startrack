class Account < ApplicationRecord
	has_many :users, dependent: :destroy
	has_many :memberships, dependent: :destroy
	has_many :clients, dependent: :destroy
	has_many :projects, dependent: :destroy
	has_many :invoices, dependent: :destroy
	has_many :contract_templates, dependent: :destroy
	has_many :contracts, dependent: :destroy
	has_many :expenses, dependent: :destroy
	has_many :business_events, dependent: :destroy
	has_many :usage_snapshots, dependent: :destroy
	has_many :recurring_invoice_schedules, dependent: :destroy
	has_many :daily_kpi_snapshots, dependent: :destroy
	has_many :tasks, dependent: :destroy
	has_many :calendar_events, dependent: :destroy
	has_one :google_calendar_connection, dependent: :destroy

	enum :plan, { free: 0, basic: 1, pro: 2 }, default: :free
	enum :status, { active: 0, suspended: 1, archived: 2 }, default: :active

	validates :name, :slug, presence: true
	validates :slug, uniqueness: true
	validates :provider_customer_id, uniqueness: true, allow_nil: true
	validates :provider_subscription_id, uniqueness: true, allow_nil: true
end
