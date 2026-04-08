module Limits
  class UsageTracker < Limits::BaseService
    def initialize(account:, resource_key:, reference_date: Date.current)
      super(account: account)
      @resource_key = resource_key
      @reference_date = reference_date
    end

    def call
      policy = Limits::Policy.new(account: account)
      current_usage = policy.usage(reference_date: reference_date)
      update_snapshot!(current_usage)

      limit_value = policy.limits[resource_key]
      usage_value = current_usage[resource_key]

      over_limit = limit_value.present? && usage_value > limit_value
      overage_details = policy.overages(reference_date: reference_date).find { |entry| entry[:key] == resource_key }

      if over_limit
        account.business_events.create!(
          event_type: "limits.overage_detected",
          metadata: {
            resource_key: resource_key,
            usage: usage_value,
            limit: limit_value,
            plan: account.plan
          },
          occurred_at: Time.current
        )
      end

      {
        over_limit: over_limit,
        usage: usage_value,
        limit: limit_value,
        overage: overage_details
      }
    end

    private

    attr_reader :resource_key, :reference_date

    def update_snapshot!(metrics)
      snapshot = account.usage_snapshots.find_or_initialize_by(period_start: reference_date.beginning_of_month)
      snapshot.metrics = metrics
      snapshot.save!
    end
  end
end