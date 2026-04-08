require "test_helper"

class BillingFlowTest < ActionDispatch::IntegrationTest
  test "redirects unauthenticated users to sign in" do
    get billing_path

    assert_redirected_to sign_in_path
  end

  test "shows billing page" do
    sign_in_admin!

    get billing_path

    assert_response :success
    assert_includes response.body, "Billing"
  end

  test "starts invoice checkout and redirects to payfast hosted url" do
    sign_in_admin!

    invoice = invoices(:one)
    with_payfast_env do
      post start_checkout_invoice_path(invoice)
    end

    assert_response :redirect
    assert_match %r{https://sandbox\.payfast\.co\.za/eng/process\?}, response.redirect_url
    invoice.reload
    assert invoice.provider_checkout_id.present?
    assert_equal "payfast", invoice.account.reload.payment_provider
  end

  test "does not start checkout when payfast payments feature is disabled" do
    sign_in_admin!

    invoice = invoices(:one)
    ENV["FEATURE_PAYFAST_PAYMENTS"] = "false"

    with_payfast_env do
      post start_checkout_invoice_path(invoice)
    end

    assert_redirected_to invoice_path(invoice)
    follow_redirect!
    assert_includes response.body, "Online payments are currently unavailable"
  ensure
    ENV.delete("FEATURE_PAYFAST_PAYMENTS")
  end

  test "processes checkout session completed webhook" do
    invoice = invoices(:one)

    payload = {
      pf_payment_id: "pf_1",
      payment_status: "COMPLETE",
      custom_str1: invoice.account_id.to_s,
      custom_str2: invoice.id.to_s,
      custom_str3: "pf_chk_done"
    }

    assert_difference("BusinessEvent.where(event_type: 'billing.checkout_completed').count", 1) do
      post payfast_webhooks_path, params: payload
    end

    assert_response :success
    invoice.reload
    assert_equal "paid", invoice.status
    assert_equal "paid", invoice.payment_status
    assert_equal "pf_chk_done", invoice.provider_checkout_id
    assert_equal "pf_1", invoice.provider_payment_id
  end

  test "ignores replayed checkout session completed webhook with same provider event id" do
    invoice = invoices(:one)

    payload = {
      pf_payment_id: "pf_replay_1",
      payment_status: "COMPLETE",
      custom_str1: invoice.account_id.to_s,
      custom_str2: invoice.id.to_s,
      custom_str3: "pf_chk_replay"
    }

    post payfast_webhooks_path, params: payload
    assert_response :success

    assert_difference("BusinessEvent.where(event_type: 'billing.webhook_replay_dropped').count", 1) do
      assert_no_difference("PaymentWebhookReceipt.count") do
        assert_no_difference("BusinessEvent.where(event_type: 'billing.checkout_completed').count") do
          post payfast_webhooks_path, params: payload
          assert_response :success
        end
      end
    end

    assert_equal "pf_replay_1", PaymentWebhookReceipt.find_by!(provider_event_id: "pf_replay_1").provider_event_id
  end

  test "returns bad request when webhook payload is empty" do
    post payfast_webhooks_path

    assert_response :bad_request
  end

  test "ignores checkout webhook when metadata account_id mismatches invoice account" do
    invoice = invoices(:one)

    payload = {
      pf_payment_id: "pf_checkout_mismatch_1",
      payment_status: "COMPLETE",
      custom_str1: accounts(:two).id.to_s,
      custom_str2: invoice.id.to_s,
      custom_str3: "pf_chk_mismatch"
    }

    assert_no_difference("BusinessEvent.where(event_type: 'billing.checkout_completed').count") do
      post payfast_webhooks_path, params: payload
    end

    assert_response :success
    invoice.reload
    assert_equal "unpaid", invoice.payment_status
  end

  test "processes customer subscription updated webhook when customer matches account" do
    account = accounts(:one)
    account.update!(provider_customer_id: "pf_cus_sub_1")

    payload = {
      provider_event_id: "pf_sub_evt_1",
      event_type: "subscription.updated",
      provider_customer_id: "pf_cus_sub_1",
      subscription_id: "sub_123",
      subscription_status: "active",
      custom_str1: account.id.to_s
    }

    assert_difference("BusinessEvent.where(event_type: 'billing.subscription_updated').count", 1) do
      post payfast_webhooks_path, params: payload
    end

    assert_response :success
    account.reload
    assert_equal "sub_123", account.provider_subscription_id
    assert_equal "active", account.provider_subscription_status
  end

  test "ignores subscription webhook when metadata account_id mismatches account" do
    account = accounts(:one)
    account.update!(provider_customer_id: "pf_cus_sub_2")

    payload = {
      provider_event_id: "pf_sub_evt_mismatch_1",
      event_type: "subscription.updated",
      provider_customer_id: "pf_cus_sub_2",
      subscription_id: "sub_mismatch",
      subscription_status: "active",
      custom_str1: "999999"
    }

    assert_no_difference("BusinessEvent.where(event_type: 'billing.subscription_updated').count") do
      post payfast_webhooks_path, params: payload
    end

    assert_response :success
    account.reload
    assert_not_equal "sub_mismatch", account.provider_subscription_id
  end

  test "processes invoice paid webhook when customer matches account" do
    account = accounts(:one)
    account.update!(provider_customer_id: "pf_cus_invoice_1")

    payload = {
      provider_event_id: "pf_invoice_evt_1",
      event_type: "invoice.paid",
      provider_customer_id: "pf_cus_invoice_1",
      amount_paid: "25.00",
      custom_str1: account.id.to_s,
      m_payment_id: "invoice-123"
    }

    assert_difference("BusinessEvent.where(event_type: 'billing.invoice_paid').count", 1) do
      post payfast_webhooks_path, params: payload
    end

    assert_response :success
  end

  test "ignores invoice paid webhook when metadata account_id mismatches account" do
    account = accounts(:one)
    account.update!(provider_customer_id: "pf_cus_invoice_2")

    payload = {
      provider_event_id: "pf_invoice_evt_mismatch_1",
      event_type: "invoice.paid",
      provider_customer_id: "pf_cus_invoice_2",
      amount_paid: "10.00",
      custom_str1: "999999",
      m_payment_id: "invoice-mismatch"
    }

    assert_no_difference("BusinessEvent.where(event_type: 'billing.invoice_paid').count") do
      post payfast_webhooks_path, params: payload
    end

    assert_response :success
  end

  test "returns unavailable when payfast webhooks are feature flagged off" do
    payload = { pf_payment_id: "pf_disabled", payment_status: "COMPLETE" }
    ENV["FEATURE_PAYFAST_PAYMENTS"] = "false"

    post payfast_webhooks_path, params: payload

    assert_response :service_unavailable
  ensure
    ENV.delete("FEATURE_PAYFAST_PAYMENTS")
  end

  private

  def sign_in_admin!
    Rack::Attack.cache.store.clear

    post web_admin_session_path, params: {
      email: users(:one).email,
      password: "Password12345!"
    }

    assert_redirected_to web_admin_root_path
  end

  def with_payfast_env
    original_merchant_id = ENV["PAYFAST_MERCHANT_ID"]
    original_merchant_key = ENV["PAYFAST_MERCHANT_KEY"]

    ENV["PAYFAST_MERCHANT_ID"] = "10000100"
    ENV["PAYFAST_MERCHANT_KEY"] = "46f0cd694581a"
    yield
  ensure
    ENV["PAYFAST_MERCHANT_ID"] = original_merchant_id
    ENV["PAYFAST_MERCHANT_KEY"] = original_merchant_key
  end
end