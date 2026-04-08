require "test_helper"

module Rollout
  class StatusReportTest < ActiveSupport::TestCase
    test "returns stage config and no mismatches for defaults" do
      report = Rollout::StatusReport.call(stage: :internal)

      assert_equal "internal", report[:stage]
      assert report[:expected_flags].any?
      assert_equal({}, report[:mismatches])
    end

    test "detects mismatch when env override changes flag" do
      ENV["FEATURE_PAYFAST_PAYMENTS"] = "false"

      report = Rollout::StatusReport.call(stage: :internal)

      assert report[:mismatches].key?(:payfast_payments)
      assert_equal true, report[:mismatches][:payfast_payments][:expected]
      assert_equal false, report[:mismatches][:payfast_payments][:actual]
    ensure
      ENV.delete("FEATURE_PAYFAST_PAYMENTS")
    end
  end
end