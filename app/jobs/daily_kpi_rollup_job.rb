class DailyKpiRollupJob < ApplicationJob
  queue_as :default

  def perform(snapshot_on = Date.current)
    Account.find_each do |account|
      Reporting::DailyKpiRollup.call(account: account, snapshot_on: snapshot_on)
    end
  end
end