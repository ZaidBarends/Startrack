# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_03_01_100000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "accounts", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.integer "plan", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "payment_provider"
    t.string "provider_customer_id"
    t.string "provider_subscription_id"
    t.string "provider_subscription_status"
    t.index ["provider_customer_id"], name: "index_accounts_on_provider_customer_id", unique: true
    t.index ["provider_subscription_id"], name: "index_accounts_on_provider_subscription_id", unique: true
    t.index ["slug"], name: "index_accounts_on_slug", unique: true
  end

  create_table "business_events", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "event_type", null: false
    t.string "entity_type"
    t.bigint "entity_id"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "event_type", "occurred_at"], name: "idx_on_account_id_event_type_occurred_at_a9761e4d18"
    t.index ["account_id"], name: "index_business_events_on_account_id"
    t.index ["entity_type", "entity_id"], name: "index_business_events_on_entity"
    t.index ["occurred_at"], name: "index_business_events_on_occurred_at"
  end

  create_table "calendar_events", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "user_id"
    t.bigint "client_id"
    t.bigint "task_id"
    t.string "title", null: false
    t.text "description"
    t.string "event_type", default: "custom", null: false
    t.string "status", default: "scheduled", null: false
    t.datetime "start_at", null: false
    t.datetime "end_at", null: false
    t.boolean "all_day", default: false, null: false
    t.string "google_event_id"
    t.string "sync_status", default: "pending", null: false
    t.text "sync_error"
    t.integer "sync_attempts_count", default: 0, null: false
    t.datetime "next_sync_retry_at"
    t.datetime "last_synced_at"
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "start_at", "end_at"], name: "index_calendar_events_on_account_and_date_range"
    t.index ["account_id", "start_at"], name: "index_calendar_events_on_account_and_start_at"
    t.index ["account_id"], name: "index_calendar_events_on_account_id"
    t.index ["client_id"], name: "index_calendar_events_on_client_id"
    t.index ["google_event_id"], name: "index_calendar_events_on_google_event_id", unique: true, where: "(google_event_id IS NOT NULL)"
    t.index ["id", "account_id"], name: "index_calendar_events_on_id_and_account_id", unique: true
    t.index ["sync_status", "next_sync_retry_at"], name: "index_calendar_events_on_sync_status_and_retry_at"
    t.index ["task_id"], name: "index_calendar_events_on_task_id"
    t.index ["user_id", "start_at"], name: "index_calendar_events_on_user_and_start_at"
    t.index ["user_id"], name: "index_calendar_events_on_user_id"
  end

  create_table "clients", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.string "company_name"
    t.string "email"
    t.string "phone"
    t.string "category"
    t.string "status", default: "active", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "email"], name: "index_clients_on_account_id_and_email"
    t.index ["account_id", "status"], name: "index_clients_on_account_id_and_status"
    t.index ["account_id"], name: "index_clients_on_account_id"
    t.index ["id", "account_id"], name: "index_clients_on_id_and_account_id", unique: true
  end

  create_table "contract_templates", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.string "contract_type"
    t.text "body", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "contract_type"], name: "index_contract_templates_on_account_id_and_contract_type"
    t.index ["account_id"], name: "index_contract_templates_on_account_id"
    t.index ["id", "account_id"], name: "index_contract_templates_on_id_and_account_id", unique: true
  end

  create_table "contracts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "client_id", null: false
    t.bigint "project_id"
    t.bigint "contract_template_id"
    t.string "title", null: false
    t.text "body"
    t.string "status", default: "draft", null: false
    t.datetime "sent_at"
    t.datetime "signed_at"
    t.date "expires_at"
    t.string "share_token", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "viewed_at"
    t.datetime "declined_at"
    t.string "signer_name"
    t.string "signer_email"
    t.string "signer_signature"
    t.string "signed_ip"
    t.string "signed_user_agent"
    t.index ["account_id", "status"], name: "index_contracts_on_account_id_and_status"
    t.index ["account_id"], name: "index_contracts_on_account_id"
    t.index ["client_id"], name: "index_contracts_on_client_id"
    t.index ["contract_template_id"], name: "index_contracts_on_contract_template_id"
    t.index ["declined_at"], name: "index_contracts_on_declined_at"
    t.index ["project_id"], name: "index_contracts_on_project_id"
    t.index ["share_token"], name: "index_contracts_on_share_token", unique: true
    t.index ["signer_email"], name: "index_contracts_on_signer_email"
    t.index ["viewed_at"], name: "index_contracts_on_viewed_at"
  end

  create_table "daily_kpi_snapshots", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.date "snapshot_on", null: false
    t.decimal "revenue_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "outstanding_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "expenses_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "profit_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.integer "overdue_invoices_count", default: 0, null: false
    t.integer "unsigned_contracts_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "snapshot_on"], name: "index_daily_kpi_snapshots_on_account_id_and_snapshot_on", unique: true
    t.index ["account_id"], name: "index_daily_kpi_snapshots_on_account_id"
  end

  create_table "expenses", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "project_id"
    t.string "vendor"
    t.string "description", null: false
    t.string "category", default: "other", null: false
    t.decimal "amount", precision: 12, scale: 2, default: "0.0", null: false
    t.date "incurred_on"
    t.boolean "tax_deductible", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "category"], name: "index_expenses_on_account_id_and_category"
    t.index ["account_id"], name: "index_expenses_on_account_id"
    t.index ["project_id"], name: "index_expenses_on_project_id"
  end

  create_table "google_calendar_connections", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "user_id"
    t.text "access_token"
    t.text "refresh_token"
    t.datetime "expires_at"
    t.string "connected_email"
    t.string "calendar_id", default: "primary", null: false
    t.boolean "sync_enabled", default: true, null: false
    t.text "last_sync_error"
    t.datetime "last_synced_at"
    t.datetime "last_refreshed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_google_calendar_connections_on_account_id", unique: true
    t.index ["sync_enabled", "expires_at"], name: "index_google_calendar_connections_on_sync_and_expires"
    t.index ["user_id"], name: "index_google_calendar_connections_on_user_id"
  end

  create_table "invoice_line_items", force: :cascade do |t|
    t.bigint "invoice_id", null: false
    t.string "description", null: false
    t.decimal "quantity", precision: 10, scale: 2, default: "1.0", null: false
    t.decimal "unit_price_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "tax_percent", precision: 5, scale: 2, default: "0.0", null: false
    t.decimal "discount_percent", precision: 5, scale: 2, default: "0.0", null: false
    t.decimal "line_total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_id"], name: "index_invoice_line_items_on_invoice_id"
  end

  create_table "invoices", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "client_id", null: false
    t.bigint "project_id"
    t.string "number", null: false
    t.date "issue_date"
    t.date "due_date"
    t.string "status", default: "draft", null: false
    t.string "currency", default: "ZAR", null: false
    t.decimal "subtotal_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "tax_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "discount_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.string "payment_status", default: "unpaid", null: false
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "sent_at"
    t.datetime "viewed_at"
    t.string "public_token"
    t.string "last_sent_to"
    t.bigint "recurring_invoice_schedule_id"
    t.date "generated_for_period"
    t.string "provider_checkout_id"
    t.string "provider_payment_id"
    t.index ["account_id", "number"], name: "index_invoices_on_account_id_and_number", unique: true
    t.index ["account_id", "status"], name: "index_invoices_on_account_id_and_status"
    t.index ["account_id"], name: "index_invoices_on_account_id"
    t.index ["client_id"], name: "index_invoices_on_client_id"
    t.index ["project_id"], name: "index_invoices_on_project_id"
    t.index ["provider_checkout_id"], name: "index_invoices_on_provider_checkout_id", unique: true
    t.index ["provider_payment_id"], name: "index_invoices_on_provider_payment_id"
    t.index ["public_token"], name: "index_invoices_on_public_token", unique: true
    t.index ["recurring_invoice_schedule_id", "generated_for_period"], name: "index_invoices_on_recurring_schedule_and_period", unique: true
    t.index ["recurring_invoice_schedule_id"], name: "index_invoices_on_recurring_invoice_schedule_id"
    t.index ["sent_at"], name: "index_invoices_on_sent_at"
    t.index ["viewed_at"], name: "index_invoices_on_viewed_at"
  end

  create_table "memberships", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "account_id", null: false
    t.integer "role", default: 2, null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "role", "status"], name: "index_memberships_on_account_id_and_role_and_status"
    t.index ["account_id"], name: "index_memberships_on_account_id"
    t.index ["user_id", "account_id"], name: "index_memberships_on_user_id_and_account_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
  end

  create_table "payment_webhook_receipts", force: :cascade do |t|
    t.bigint "account_id"
    t.string "provider", null: false
    t.string "provider_event_id", null: false
    t.string "event_type", null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "processed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_payment_webhook_receipts_on_account_id"
    t.index ["provider", "provider_event_id"], name: "index_payment_receipts_on_provider_and_event_id", unique: true
  end

  create_table "projects", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "client_id", null: false
    t.string "title", null: false
    t.string "status", default: "active", null: false
    t.date "starts_on"
    t.date "ends_on"
    t.decimal "hourly_rate", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "budget_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "status"], name: "index_projects_on_account_id_and_status"
    t.index ["account_id"], name: "index_projects_on_account_id"
    t.index ["client_id"], name: "index_projects_on_client_id"
    t.index ["id", "account_id"], name: "index_projects_on_id_and_account_id", unique: true
  end

  create_table "public_access_challenges", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "challengeable_type", null: false
    t.bigint "challengeable_id", null: false
    t.string "recipient_email", null: false
    t.string "code_digest", null: false
    t.integer "attempts_count", default: 0, null: false
    t.datetime "last_sent_at", null: false
    t.datetime "expires_at", null: false
    t.datetime "consumed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_public_access_challenges_on_account_id"
    t.index ["challengeable_type", "challengeable_id", "recipient_email"], name: "idx_public_access_challenge_lookup"
    t.index ["challengeable_type", "challengeable_id"], name: "index_public_access_challenges_on_challengeable"
    t.index ["expires_at"], name: "index_public_access_challenges_on_expires_at"
  end

  create_table "recurring_invoice_schedules", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "source_invoice_id", null: false
    t.string "name", null: false
    t.string "frequency", default: "monthly", null: false
    t.integer "interval_count", default: 1, null: false
    t.integer "payment_terms_days", default: 14, null: false
    t.date "next_run_on", null: false
    t.date "ends_on"
    t.string "status", default: "active", null: false
    t.boolean "auto_send", default: false, null: false
    t.datetime "last_run_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "status", "next_run_on"], name: "index_recurring_schedules_on_account_status_next_run"
    t.index ["account_id"], name: "index_recurring_invoice_schedules_on_account_id"
    t.index ["id", "account_id"], name: "index_recurring_invoice_schedules_on_id_and_account_id", unique: true
    t.index ["source_invoice_id"], name: "index_recurring_invoice_schedules_on_source_invoice_id"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "tasks", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "client_id"
    t.bigint "project_id"
    t.string "title", null: false
    t.text "description"
    t.string "status", default: "todo", null: false
    t.string "priority", default: "medium", null: false
    t.date "due_date"
    t.integer "estimated_duration_minutes", default: 0, null: false
    t.boolean "is_template", default: false, null: false
    t.string "template_category"
    t.datetime "scheduled_start_at"
    t.datetime "scheduled_end_at"
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "is_template", "template_category"], name: "index_tasks_on_account_template_category"
    t.index ["account_id", "status", "due_date"], name: "index_tasks_on_account_status_due_date"
    t.index ["account_id"], name: "index_tasks_on_account_id"
    t.index ["client_id"], name: "index_tasks_on_client_id"
    t.index ["due_date"], name: "index_tasks_on_due_date"
    t.index ["id", "account_id"], name: "index_tasks_on_id_and_account_id", unique: true
    t.index ["project_id"], name: "index_tasks_on_project_id"
    t.index ["status"], name: "index_tasks_on_status"
  end

  create_table "usage_snapshots", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.date "period_start", null: false
    t.jsonb "metrics", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "period_start"], name: "index_usage_snapshots_on_account_id_and_period_start", unique: true
    t.index ["account_id"], name: "index_usage_snapshots_on_account_id"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "name", null: false
    t.string "email", null: false
    t.integer "role", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "password_digest"
    t.jsonb "dashboard_preferences", default: {}, null: false
    t.index ["account_id", "email"], name: "index_users_on_account_id_and_email", unique: true
    t.index ["account_id"], name: "index_users_on_account_id"
    t.index ["dashboard_preferences"], name: "index_users_on_dashboard_preferences", using: :gin
  end

  add_foreign_key "business_events", "accounts"
  add_foreign_key "calendar_events", "accounts"
  add_foreign_key "calendar_events", "clients"
  add_foreign_key "calendar_events", "clients", column: ["client_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_calendar_events_client_account", on_delete: :nullify
  add_foreign_key "calendar_events", "tasks"
  add_foreign_key "calendar_events", "tasks", column: ["task_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_calendar_events_task_account", on_delete: :nullify
  add_foreign_key "calendar_events", "users"
  add_foreign_key "clients", "accounts"
  add_foreign_key "contract_templates", "accounts"
  add_foreign_key "contracts", "accounts"
  add_foreign_key "contracts", "clients"
  add_foreign_key "contracts", "clients", column: ["client_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_contracts_client_account", on_delete: :restrict
  add_foreign_key "contracts", "contract_templates"
  add_foreign_key "contracts", "contract_templates", column: ["contract_template_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_contracts_template_account", on_delete: :nullify
  add_foreign_key "contracts", "projects"
  add_foreign_key "contracts", "projects", column: ["project_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_contracts_project_account", on_delete: :nullify
  add_foreign_key "daily_kpi_snapshots", "accounts"
  add_foreign_key "expenses", "accounts"
  add_foreign_key "expenses", "projects"
  add_foreign_key "expenses", "projects", column: ["project_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_expenses_project_account", on_delete: :nullify
  add_foreign_key "google_calendar_connections", "accounts"
  add_foreign_key "google_calendar_connections", "users"
  add_foreign_key "invoice_line_items", "invoices"
  add_foreign_key "invoices", "accounts"
  add_foreign_key "invoices", "clients"
  add_foreign_key "invoices", "clients", column: ["client_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_invoices_client_account", on_delete: :restrict
  add_foreign_key "invoices", "projects"
  add_foreign_key "invoices", "projects", column: ["project_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_invoices_project_account", on_delete: :nullify
  add_foreign_key "invoices", "recurring_invoice_schedules"
  add_foreign_key "invoices", "recurring_invoice_schedules", column: ["recurring_invoice_schedule_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_invoices_schedule_account", on_delete: :nullify
  add_foreign_key "memberships", "accounts"
  add_foreign_key "memberships", "users"
  add_foreign_key "payment_webhook_receipts", "accounts"
  add_foreign_key "projects", "accounts"
  add_foreign_key "projects", "clients"
  add_foreign_key "projects", "clients", column: ["client_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_projects_client_account", on_delete: :restrict
  add_foreign_key "public_access_challenges", "accounts"
  add_foreign_key "recurring_invoice_schedules", "accounts"
  add_foreign_key "recurring_invoice_schedules", "invoices", column: "source_invoice_id"
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "tasks", "accounts"
  add_foreign_key "tasks", "clients"
  add_foreign_key "tasks", "clients", column: ["client_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_tasks_client_account", on_delete: :nullify
  add_foreign_key "tasks", "projects"
  add_foreign_key "tasks", "projects", column: ["project_id", "account_id"], primary_key: ["id", "account_id"], name: "fk_tasks_project_account", on_delete: :nullify
  add_foreign_key "usage_snapshots", "accounts"
  add_foreign_key "users", "accounts"
end
