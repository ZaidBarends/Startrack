class CreateTasksCalendarAndGoogleConnections < ActiveRecord::Migration[8.0]
  def change
    create_table :tasks do |t|
      t.references :account, null: false, foreign_key: true
      t.references :client, null: true, foreign_key: true
      t.references :project, null: true, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.string :status, null: false, default: "todo"
      t.string :priority, null: false, default: "medium"
      t.date :due_date
      t.integer :estimated_duration_minutes, null: false, default: 0
      t.boolean :is_template, null: false, default: false
      t.string :template_category
      t.datetime :scheduled_start_at
      t.datetime :scheduled_end_at
      t.datetime :archived_at

      t.timestamps
    end

    add_index :tasks, :status
    add_index :tasks, :due_date
    add_index :tasks, [:account_id, :status, :due_date], name: "index_tasks_on_account_status_due_date"
    add_index :tasks, [:account_id, :is_template, :template_category], name: "index_tasks_on_account_template_category"
    add_index :tasks, [:id, :account_id], unique: true

    create_table :calendar_events do |t|
      t.references :account, null: false, foreign_key: true
      t.references :user, null: true, foreign_key: true
      t.references :client, null: true, foreign_key: true
      t.references :task, null: true, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.string :event_type, null: false, default: "custom"
      t.string :status, null: false, default: "scheduled"
      t.datetime :start_at, null: false
      t.datetime :end_at, null: false
      t.boolean :all_day, null: false, default: false
      t.string :google_event_id
      t.string :sync_status, null: false, default: "pending"
      t.text :sync_error
      t.integer :sync_attempts_count, null: false, default: 0
      t.datetime :next_sync_retry_at
      t.datetime :last_synced_at
      t.datetime :archived_at

      t.timestamps
    end

    add_index :calendar_events, [:user_id, :start_at], name: "index_calendar_events_on_user_and_start_at"
    add_index :calendar_events, [:account_id, :start_at], name: "index_calendar_events_on_account_and_start_at"
    add_index :calendar_events, [:account_id, :start_at, :end_at], name: "index_calendar_events_on_account_and_date_range"
    add_index :calendar_events, [:sync_status, :next_sync_retry_at], name: "index_calendar_events_on_sync_status_and_retry_at"
    add_index :calendar_events, :google_event_id, unique: true, where: "google_event_id IS NOT NULL"
    add_index :calendar_events, [:id, :account_id], unique: true

    create_table :google_calendar_connections do |t|
      t.references :account, null: false, foreign_key: true, index: { unique: true }
      t.references :user, null: true, foreign_key: true
      t.text :access_token
      t.text :refresh_token
      t.datetime :expires_at
      t.string :connected_email
      t.string :calendar_id, null: false, default: "primary"
      t.boolean :sync_enabled, null: false, default: true
      t.text :last_sync_error
      t.datetime :last_synced_at
      t.datetime :last_refreshed_at

      t.timestamps
    end

    add_index :google_calendar_connections, [:sync_enabled, :expires_at], name: "index_google_calendar_connections_on_sync_and_expires"

    add_foreign_key :tasks, :clients, column: [:client_id, :account_id], primary_key: [:id, :account_id], name: "fk_tasks_client_account", on_delete: :nullify
    add_foreign_key :tasks, :projects, column: [:project_id, :account_id], primary_key: [:id, :account_id], name: "fk_tasks_project_account", on_delete: :nullify
    add_foreign_key :calendar_events, :tasks, column: [:task_id, :account_id], primary_key: [:id, :account_id], name: "fk_calendar_events_task_account", on_delete: :nullify
    add_foreign_key :calendar_events, :clients, column: [:client_id, :account_id], primary_key: [:id, :account_id], name: "fk_calendar_events_client_account", on_delete: :nullify
  end
end