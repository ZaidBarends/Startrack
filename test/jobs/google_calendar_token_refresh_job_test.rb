require "test_helper"

class GoogleCalendarTokenRefreshJobTest < ActiveJob::TestCase
  setup do
    ensure_encryption_keys!
  end

  test "does nothing when google sync feature disabled" do
    with_feature_flag_override("google_calendar_sync", false) do
      original_call = Integrations::GoogleCalendar::TokenRefresher.method(:call)
      call_count = 0
      Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call) do |connection:|
        call_count += 1
      end

      begin
        GoogleCalendarTokenRefreshJob.perform_now
      ensure
        Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call, original_call)
      end

      assert_equal 0, call_count
    end
  end

  test "refreshes only sync-enabled connections expiring soon" do
    due_account = Account.create!(name: "Due Account", slug: "due-account-#{SecureRandom.hex(4)}", plan: :free, status: :active)
    due_user = User.create!(
      account: due_account,
      name: "Due User",
      email: "due-#{SecureRandom.hex(4)}@example.test",
      role: :owner,
      status: :active,
      password: "Password12345!",
      password_confirmation: "Password12345!"
    )

    future_account = Account.create!(name: "Future Account", slug: "future-account-#{SecureRandom.hex(4)}", plan: :free, status: :active)
    future_user = User.create!(
      account: future_account,
      name: "Future User",
      email: "future-#{SecureRandom.hex(4)}@example.test",
      role: :owner,
      status: :active,
      password: "Password12345!",
      password_confirmation: "Password12345!"
    )

    disabled_account = Account.create!(name: "Disabled Account", slug: "disabled-account-#{SecureRandom.hex(4)}", plan: :free, status: :active)
    disabled_user = User.create!(
      account: disabled_account,
      name: "Disabled User",
      email: "disabled-#{SecureRandom.hex(4)}@example.test",
      role: :owner,
      status: :active,
      password: "Password12345!",
      password_confirmation: "Password12345!"
    )

    due_connection = GoogleCalendarConnection.create!(
      account: due_account,
      user: due_user,
      access_token: "due-access",
      refresh_token: "due-refresh",
      expires_at: 5.minutes.from_now,
      sync_enabled: true
    )

    GoogleCalendarConnection.create!(
      account: future_account,
      user: future_user,
      access_token: "not-due-access",
      refresh_token: "not-due-refresh",
      expires_at: 4.hours.from_now,
      sync_enabled: true
    )

    GoogleCalendarConnection.create!(
      account: disabled_account,
      user: disabled_user,
      access_token: "disabled-access",
      refresh_token: "disabled-refresh",
      expires_at: 5.minutes.from_now,
      sync_enabled: false
    )

    refreshed_ids = []
    original_call = Integrations::GoogleCalendar::TokenRefresher.method(:call)
    Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call) do |connection:|
      refreshed_ids << connection.id
      connection
    end

    begin
      GoogleCalendarTokenRefreshJob.perform_now
    ensure
      Integrations::GoogleCalendar::TokenRefresher.singleton_class.define_method(:call, original_call)
    end

    assert_equal [due_connection.id], refreshed_ids
  end

  private

  def ensure_encryption_keys!
    encryption_config = Rails.application.config.active_record.encryption
    encryption_config.primary_key ||= SecureRandom.hex(32)
    encryption_config.deterministic_key ||= SecureRandom.hex(32)
    encryption_config.key_derivation_salt ||= SecureRandom.hex(32)

    ActiveRecord::Encryption.configure(
      primary_key: encryption_config.primary_key,
      deterministic_key: encryption_config.deterministic_key,
      key_derivation_salt: encryption_config.key_derivation_salt
    )
  end

  def with_feature_flag_override(key, value)
    env_key = "FEATURE_#{key.upcase}"
    previous = ENV[env_key]
    ENV[env_key] = value.to_s
    yield
  ensure
    previous.nil? ? ENV.delete(env_key) : ENV[env_key] = previous
  end
end