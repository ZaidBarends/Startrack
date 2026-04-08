require "test_helper"

class InvoiceTest < ActiveSupport::TestCase
  test "requires number" do
    invoice = Invoice.new(account: accounts(:one), client: clients(:one))

    assert_not invoice.valid?
    assert_includes invoice.errors[:number], "can't be blank"
    assert_equal "ZAR", invoice.currency
  end

  test "number is unique within account" do
    existing = invoices(:one)
    duplicate = Invoice.new(account: existing.account, client: existing.client, number: existing.number, currency: "ZAR")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:number], "has already been taken"
  end

  test "recalculates totals from line items" do
    invoice = Invoice.new(account: accounts(:one), client: clients(:one), number: "INV-CALC", currency: "ZAR")
    invoice.invoice_line_items.build(description: "Work A", quantity: 2, unit_price_amount: 10.00, tax_percent: 10, discount_percent: 0)
    invoice.invoice_line_items.build(description: "Work B", quantity: 1, unit_price_amount: 20.00, tax_percent: 0, discount_percent: 25)

    assert invoice.valid?
    assert_equal BigDecimal("40.0"), invoice.subtotal_amount
    assert_equal BigDecimal("2.0"), invoice.tax_amount
    assert_equal BigDecimal("5.0"), invoice.discount_amount
    assert_equal BigDecimal("37.0"), invoice.total_amount
  end

  test "ignores line items marked for destruction in totals" do
    invoice = invoices(:one)
    first_item = invoice.invoice_line_items.first
    invoice.assign_attributes(invoice_line_items_attributes: { "0" => { id: first_item.id, _destroy: "1" } })

    assert invoice.valid?
    assert_equal BigDecimal("500.0"), invoice.subtotal_amount
  end

  test "assigns public token automatically" do
    invoice = Invoice.new(
      account: accounts(:one),
      client: clients(:one),
      project: projects(:one),
      number: "INV-TOKEN-1",
      currency: "ZAR"
    )

    invoice.valid?

    assert invoice.public_token.present?
  end

  test "client must belong to the same account" do
    invoice = Invoice.new(
      account: accounts(:one),
      client: clients(:two),
      number: "INV-CROSS-1",
      currency: "ZAR"
    )

    assert_not invoice.valid?
    assert_includes invoice.errors[:client], "must belong to the same account"
  end
end
