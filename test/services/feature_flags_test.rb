require "test_helper"

class FeatureFlagsTest < ActiveSupport::TestCase
  test "reads enabled flag from configuration" do
    assert_equal true, FeatureFlags.enabled?(:public_signing)
  end

  test "supports env var override" do
    ENV["FEATURE_PUBLIC_SIGNING"] = "false"

    assert_equal false, FeatureFlags.enabled?(:public_signing)
  ensure
    ENV.delete("FEATURE_PUBLIC_SIGNING")
  end
end