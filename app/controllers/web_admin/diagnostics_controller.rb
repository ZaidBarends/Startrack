module WebAdmin
  class DiagnosticsController < BaseController
    def show
      @flags = (Rails.configuration.x.feature_flags || {}).to_h
      @rollout = Rollout::StatusReport.call
      @webhook_events = current_account.business_events
                                     .where("event_type LIKE ?", "billing.%")
                                     .recent
                                     .limit(20)
      @security_events = current_account.business_events
                                       .where("event_type LIKE ?", "web_admin.%")
                                       .recent
                                       .limit(20)
      @processed_webhooks = PaymentWebhookReceipt.where(account_id: current_account.id)
                                                .recent
                                                .limit(20)
    end
  end
end
