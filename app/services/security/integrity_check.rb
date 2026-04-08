module Security
  class IntegrityCheck < ApplicationService
    def initialize(account: nil)
      @account = account
    end

    def call
      checks_payload = checks

      {
        account_scope: account.present? ? :single_account : :all_accounts,
        checks: checks_payload.transform_values { |value| value[:count] },
        details: checks_payload.transform_values { |value| value[:details] },
        ok: checks_payload.values.all? { |value| value[:count] == 0 }
      }
    end

    private

    attr_reader :account

    def accounts_scope
      account.present? ? Account.where(id: account.id) : Account.all
    end

    def checks
      {
        active_accounts_without_active_owner: active_accounts_without_active_owner,
        active_memberships_for_disabled_users: active_memberships_for_disabled_users,
        expired_unconsumed_otp_challenges: expired_unconsumed_otp_challenges,
        webhook_receipts_without_account: webhook_receipts_without_account
      }
    end

    def active_accounts_without_active_owner
      account_ids = accounts_scope.select do |record|
        record.memberships.active.owner.none?
      end.map(&:id)

      {
        count: account_ids.count,
        details: { account_ids: account_ids.first(20) }
      }
    end

    def active_memberships_for_disabled_users
      relation = Membership.joins(:user)
                           .where(account_id: accounts_scope.select(:id), status: :active)
                           .where(users: { status: User.statuses[:disabled] })

      {
        count: relation.count,
        details: { membership_ids: relation.limit(20).pluck(:id) }
      }
    end

    def expired_unconsumed_otp_challenges
      relation = PublicAccessChallenge.where(account_id: accounts_scope.select(:id), consumed_at: nil)
                                      .where("expires_at <= ?", Time.current)

      {
        count: relation.count,
        details: { challenge_ids: relation.limit(20).pluck(:id) }
      }
    end

    def webhook_receipts_without_account
      relation = PaymentWebhookReceipt.where(account_id: nil)

      {
        count: relation.count,
        details: { receipt_ids: relation.limit(20).pluck(:id) }
      }
    end
  end
end