namespace :phase8 do
  desc "Backfill legacy contract/invoice lifecycle fields"
  task backfill_lifecycle: :environment do
    result = Backfills::InitializeLifecycleFields.call

    puts "Phase 8 lifecycle backfill completed"
    puts "- Contracts updated: #{result[:contracts_updated]}"
    puts "- Invoices updated: #{result[:invoices_updated]}"
    puts "- Summary events created: #{result[:events_created]}"
  end

  desc "Print rollout stage status and feature flag mismatches"
  task :rollout_report, [:stage] => :environment do |_task, args|
    report = Rollout::StatusReport.call(stage: args[:stage])

    puts "Rollout stage: #{report[:stage]}"
    puts "Description: #{report[:description]}"
    puts "Expected flags: #{report[:expected_flags]}"
    puts "Actual flags: #{report[:actual_flags]}"

    if report[:mismatches].empty?
      puts "Mismatches: none"
    else
      puts "Mismatches: #{report[:mismatches]}"
    end
  end

  desc "Capture post-release metrics summary for the last N days (default: 7)"
  task :capture_metrics, [:days] => :environment do |_task, args|
    days = args[:days].presence&.to_i || 7
    summary = Reporting::PostReleaseSummary.call(from: days.days.ago.to_date, to: Date.current)

    puts "Phase 8 post-release summary"
    puts summary
  end
end