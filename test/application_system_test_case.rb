require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  setup do
    skip "System browser not available" unless self.class.system_browser_available?
  end

  def self.system_browser_available?
    @system_browser_available ||= %w[google-chrome chromium chromium-browser].any? do |binary|
      system("command -v #{binary} > /dev/null 2>&1")
    end
  end
end
