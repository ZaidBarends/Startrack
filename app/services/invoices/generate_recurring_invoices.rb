module Invoices
  class GenerateRecurringInvoices < ApplicationService
    def initialize(account: nil, reference_date: Date.current)
      @account = account
      @reference_date = reference_date
    end

    def call
      return [] unless FeatureFlags.enabled?(:recurring_generation)

      schedules_scope.find_each.each_with_object([]) do |schedule, generated|
        invoice = Invoices::GenerateFromSchedule.call(schedule: schedule, reference_date: reference_date)
        generated << invoice if invoice.present?
      end
    end

    private

    attr_reader :account, :reference_date

    def schedules_scope
      scope = RecurringInvoiceSchedule.due(reference_date).includes(:source_invoice, :account)
      account.present? ? scope.where(account_id: account.id) : scope
    end
  end
end