class RecurringInvoiceGenerationJob < ApplicationJob
  queue_as :default

  def perform
    return unless FeatureFlags.enabled?(:recurring_generation)

    Invoices::GenerateRecurringInvoices.call
  end
end