namespace :security_phase8 do
  desc "Run security integrity checks before stage promotion"
  task integrity_check: :environment do
    result = Security::IntegrityCheck.call

    puts "Security Phase 8 integrity check"
    result[:checks].each do |key, value|
      puts "- #{key}: #{value}"
    end

    unless result[:ok]
      puts "Details:"
      result[:details].each do |key, value|
        next if value.blank?

        puts "  - #{key}: #{value}"
      end
    end

    puts "Overall status: #{result[:ok] ? 'ok' : 'failed'}"
  end

  desc "Print rollout stage status for security flags"
  task :rollout_report, [:stage] => :environment do |_task, args|
    report = Rollout::StatusReport.call(stage: args[:stage])

    puts "Security rollout stage: #{report[:stage]}"
    puts "Description: #{report[:description]}"
    puts "Expected flags: #{report[:expected_flags]}"
    puts "Actual flags: #{report[:actual_flags]}"

    if report[:mismatches].empty?
      puts "Mismatches: none"
    else
      puts "Mismatches: #{report[:mismatches]}"
    end
  end

  desc "Capture security metrics summary for the last N days (default: 7)"
  task :capture_metrics, [:days] => :environment do |_task, args|
    days = args[:days].presence&.to_i || 7
    summary = Reporting::SecurityPostReleaseSummary.call(from: days.days.ago.to_date, to: Date.current)

    puts "Security Phase 8 post-release summary"
    puts summary
  end
end