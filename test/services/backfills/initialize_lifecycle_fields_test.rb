require "test_helper"

module Backfills
  class InitializeLifecycleFieldsTest < ActiveSupport::TestCase
    test "normalizes legacy contract and invoice states" do
      account = accounts(:one)

      legacy_contract = Contract.create!(
        account: account,
        client: clients(:one),
        project: projects(:one),
        title: "Legacy Contract",
        status: "sent",
        signed_at: Time.current,
        share_token: SecureRandom.hex(16)
      )

      legacy_invoice = Invoice.create!(
        account: account,
        client: clients(:one),
        project: projects(:one),
        number: "INV-LEGACY-1",
        status: "draft",
        payment_status: "unpaid",
        paid_at: Time.current,
        currency: "USD"
      )
      legacy_invoice.update_column(:public_token, nil)

      result = Backfills::InitializeLifecycleFields.call(account: account)

      assert_equal 1, result[:events_created]
      assert_operator result[:contracts_updated], :>=, 1
      assert_operator result[:invoices_updated], :>=, 1

      legacy_contract.reload
      assert_equal "signed", legacy_contract.status

      legacy_invoice.reload
      assert_equal "paid", legacy_invoice.status
      assert_equal "paid", legacy_invoice.payment_status
      assert legacy_invoice.public_token.present?
    end
  end
end