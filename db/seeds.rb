account = Account.find_or_create_by!(slug: "default") do |record|
	record.name = "Default Workspace"
	record.plan = :free
	record.status = :active
end

client = account.clients.find_or_create_by!(email: "contact@acme.test") do |record|
	record.name = "Acme Co"
	record.company_name = "Acme Co"
	record.phone = "+1-555-0101"
	record.category = "retainer"
	record.status = "active"
	record.notes = "Main demo client"
end

project = account.projects.find_or_create_by!(title: "Website Redesign") do |record|
	record.client = client
	record.status = "active"
	record.starts_on = Date.current.beginning_of_month
	record.ends_on = Date.current.end_of_month
	record.hourly_rate = 120
	record.budget_amount = 5000.00
	record.description = "Marketing website refresh"
end

template = account.contract_templates.find_or_create_by!(name: "Standard Services Agreement") do |record|
	record.contract_type = "services"
	record.body = "This agreement is between {{client_name}} and {{freelancer_name}} for the Website Redesign project."
	record.active = true
end

account.contracts.find_or_create_by!(title: "Acme Services Agreement") do |record|
	record.client = client
	record.project = project
	record.contract_template = template
	record.body = template.body
	record.status = "sent"
	record.sent_at = Time.current
	record.expires_at = Date.current + 14.days
	record.share_token = "seed-acme-contract-token"
end

invoice = account.invoices.find_or_create_by!(number: "INV-1001") do |record|
	record.client = client
	record.project = project
	record.issue_date = Date.current
	record.due_date = Date.current + 14.days
	record.status = "sent"
	record.payment_status = "unpaid"
	record.currency = "ZAR"
end

if invoice.invoice_line_items.empty?
	invoice.invoice_line_items.build(
		description: "UI design",
		quantity: 10,
		unit_price_amount: 120.00,
		tax_percent: 10,
		discount_percent: 0
	)

	invoice.invoice_line_items.build(
		description: "Frontend implementation",
		quantity: 20,
		unit_price_amount: 90.00,
		tax_percent: 10,
		discount_percent: 5
	)

	invoice.save!
end

account.expenses.find_or_create_by!(description: "Design assets subscription") do |record|
	record.project = project
	record.vendor = "Example Assets"
	record.category = "software"
	record.amount = 29.00
	record.incurred_on = Date.current
	record.tax_deductible = true
end

root_user = account.users.find_or_initialize_by(email: "root")
root_user.name = "Root Admin"
root_user.role = :owner
root_user.status = :active
root_user.password = "password123"
root_user.password_confirmation = "password123"
root_user.save!

root_membership = Membership.find_or_initialize_by(user: root_user, account: account)
root_membership.role = :owner
root_membership.status = :active
root_membership.save!
