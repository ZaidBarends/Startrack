module Limits
  class Policy < Limits::BaseService
    PLAN_LIMITS = {
      "free" => {
        clients_total: 3,
        projects_total: 5,
        invoices_monthly: 5,
        contracts_monthly: 3
      },
      "basic" => {
        clients_total: 25,
        projects_total: 50,
        invoices_monthly: 50,
        contracts_monthly: 25
      },
      "pro" => {
        clients_total: nil,
        projects_total: nil,
        invoices_monthly: nil,
        contracts_monthly: nil
      }
    }.freeze

    LABELS = {
      clients_total: "clients",
      projects_total: "projects",
      invoices_monthly: "monthly invoices",
      contracts_monthly: "monthly contracts"
    }.freeze

    def limits
      PLAN_LIMITS.fetch(account.plan)
    end

    def usage(reference_date: Date.current)
      month_range = reference_date.beginning_of_month..reference_date.end_of_month

      {
        clients_total: account.clients.count,
        projects_total: account.projects.count,
        invoices_monthly: account.invoices.where(created_at: month_range).count,
        contracts_monthly: account.contracts.where(created_at: month_range).count
      }
    end

    def overages(reference_date: Date.current)
      current_usage = usage(reference_date: reference_date)

      limits.each_with_object([]) do |(key, limit), list|
        next if limit.nil?

        current_value = current_usage[key]
        next unless current_value > limit

        list << {
          key: key,
          label: LABELS.fetch(key),
          usage: current_value,
          limit: limit,
          over_by: current_value - limit
        }
      end
    end
  end
end