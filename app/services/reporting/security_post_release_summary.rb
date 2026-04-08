module Reporting
  class SecurityPostReleaseSummary < ApplicationService
    def initialize(account: nil, from: 7.days.ago.to_date, to: Date.current)
      @account = account
      @from = from
      @to = to
    end

    def call
      {
        window: { from: from, to: to },
        account_scope: account.present? ? :single_account : :all_accounts,
        events: security_event_counts,
        webhooks: webhook_metrics,
        otp: otp_metrics
      }
    end

    private

    attr_reader :account, :from, :to

    def accounts_scope
      account.present? ? Account.where(id: account.id) : Account.all
    end

    def events_scope
      BusinessEvent.where(account_id: accounts_scope.select(:id)).where(occurred_at: from.beginning_of_day..to.end_of_day)
    end

    def webhook_scope
      PaymentWebhookReceipt.where(account_id: accounts_scope.select(:id)).where(created_at: from.beginning_of_day..to.end_of_day)
    end

    def otp_scope
      PublicAccessChallenge.where(account_id: accounts_scope.select(:id)).where(created_at: from.beginning_of_day..to.end_of_day)
    end

    def security_event_counts
      {
        authorization_denied: events_scope.where(event_type: "security.authorization.denied").count,
        web_admin_actions: events_scope.where("event_type LIKE ?", "web_admin.%").count,
        otp_requested: events_scope.where(event_type: "public_access.otp_requested").count,
        otp_verified: events_scope.where(event_type: "public_access.otp_verified").count,
        otp_failed: events_scope.where(event_type: "public_access.otp_failed").count,
        webhook_replay_dropped: events_scope.where(event_type: "billing.webhook_replay_dropped").count
      }
    end

    def webhook_metrics
      {
        processed: webhook_scope.count,
        unique_event_types: webhook_scope.distinct.count(:event_type),
        without_account: PaymentWebhookReceipt.where(account_id: nil).where(created_at: from.beginning_of_day..to.end_of_day).count
      }
    end

    def otp_metrics
      {
        issued: otp_scope.count,
        consumed: otp_scope.where.not(consumed_at: nil).count,
        expired_unconsumed: PublicAccessChallenge.where(account_id: accounts_scope.select(:id), consumed_at: nil)
                                                 .where("expires_at <= ?", Time.current)
                                                 .count
      }
    end
  end
end