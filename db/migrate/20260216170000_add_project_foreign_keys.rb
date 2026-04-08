class AddProjectForeignKeys < ActiveRecord::Migration[8.0]
  def change
    add_foreign_key :invoices, :projects
    add_foreign_key :contracts, :projects
    add_foreign_key :expenses, :projects
  end
end
