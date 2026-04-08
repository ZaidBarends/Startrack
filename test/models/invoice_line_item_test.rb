require "test_helper"

class InvoiceLineItemTest < ActiveSupport::TestCase
  test "requires description and positive quantity" do
    item = InvoiceLineItem.new(invoice: invoices(:one), description: "", quantity: 0, unit_price_amount: 100, line_total_amount: 100)

    assert_not item.valid?
    assert_includes item.errors[:description], "can't be blank"
    assert_includes item.errors[:quantity], "must be greater than 0"
  end

  test "unit and total cents must be non-negative" do
    item = InvoiceLineItem.new(invoice: invoices(:one), description: "Bad", quantity: 1, unit_price_amount: -1, line_total_amount: -1)

    assert_not item.valid?
    assert_includes item.errors[:unit_price_amount], "must be greater than or equal to 0"
    assert_includes item.errors[:line_total_amount], "must be greater than or equal to 0"
  end
end
