class AddTenancyCompositeForeignKeys < ActiveRecord::Migration[8.0]
  def up
    add_unique_pair_indexes
    add_composite_foreign_keys
  end

  def down
    remove_composite_foreign_keys
    remove_unique_pair_indexes
  end

  private

  def add_unique_pair_indexes
    add_index :clients, [:id, :account_id], unique: true
    add_index :projects, [:id, :account_id], unique: true
    add_index :contract_templates, [:id, :account_id], unique: true
    add_index :recurring_invoice_schedules, [:id, :account_id], unique: true
  end

  def remove_unique_pair_indexes
    remove_index :clients, [:id, :account_id]
    remove_index :projects, [:id, :account_id]
    remove_index :contract_templates, [:id, :account_id]
    remove_index :recurring_invoice_schedules, [:id, :account_id]
  end

  def add_composite_foreign_keys
    execute <<~SQL
      ALTER TABLE invoices
      ADD CONSTRAINT fk_invoices_client_account
      FOREIGN KEY (client_id, account_id)
      REFERENCES clients (id, account_id)
      ON DELETE RESTRICT;
    SQL

    execute <<~SQL
      ALTER TABLE invoices
      ADD CONSTRAINT fk_invoices_project_account
      FOREIGN KEY (project_id, account_id)
      REFERENCES projects (id, account_id)
      ON DELETE SET NULL;
    SQL

    execute <<~SQL
      ALTER TABLE invoices
      ADD CONSTRAINT fk_invoices_schedule_account
      FOREIGN KEY (recurring_invoice_schedule_id, account_id)
      REFERENCES recurring_invoice_schedules (id, account_id)
      ON DELETE SET NULL;
    SQL

    execute <<~SQL
      ALTER TABLE contracts
      ADD CONSTRAINT fk_contracts_client_account
      FOREIGN KEY (client_id, account_id)
      REFERENCES clients (id, account_id)
      ON DELETE RESTRICT;
    SQL

    execute <<~SQL
      ALTER TABLE contracts
      ADD CONSTRAINT fk_contracts_project_account
      FOREIGN KEY (project_id, account_id)
      REFERENCES projects (id, account_id)
      ON DELETE SET NULL;
    SQL

    execute <<~SQL
      ALTER TABLE contracts
      ADD CONSTRAINT fk_contracts_template_account
      FOREIGN KEY (contract_template_id, account_id)
      REFERENCES contract_templates (id, account_id)
      ON DELETE SET NULL;
    SQL

    execute <<~SQL
      ALTER TABLE projects
      ADD CONSTRAINT fk_projects_client_account
      FOREIGN KEY (client_id, account_id)
      REFERENCES clients (id, account_id)
      ON DELETE RESTRICT;
    SQL

    execute <<~SQL
      ALTER TABLE expenses
      ADD CONSTRAINT fk_expenses_project_account
      FOREIGN KEY (project_id, account_id)
      REFERENCES projects (id, account_id)
      ON DELETE SET NULL;
    SQL
  end

  def remove_composite_foreign_keys
    execute("ALTER TABLE expenses DROP CONSTRAINT IF EXISTS fk_expenses_project_account;")
    execute("ALTER TABLE projects DROP CONSTRAINT IF EXISTS fk_projects_client_account;")
    execute("ALTER TABLE contracts DROP CONSTRAINT IF EXISTS fk_contracts_template_account;")
    execute("ALTER TABLE contracts DROP CONSTRAINT IF EXISTS fk_contracts_project_account;")
    execute("ALTER TABLE contracts DROP CONSTRAINT IF EXISTS fk_contracts_client_account;")
    execute("ALTER TABLE invoices DROP CONSTRAINT IF EXISTS fk_invoices_schedule_account;")
    execute("ALTER TABLE invoices DROP CONSTRAINT IF EXISTS fk_invoices_project_account;")
    execute("ALTER TABLE invoices DROP CONSTRAINT IF EXISTS fk_invoices_client_account;")
  end
end
