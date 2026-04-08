class GoogleCalendarConnectionsController < ApplicationController
  before_action :require_user_authentication!
  before_action :ensure_google_calendar_sync_enabled!

  def show
    @connection = current_account.google_calendar_connection
  end

  def create
    state = SecureRandom.hex(24)
    session[:google_oauth_state] = state

    redirect_to Integrations::GoogleCalendar::OauthClient.new.authorization_url(state: state), allow_other_host: true
  end

  def callback
    if params[:state].blank? || params[:state] != session.delete(:google_oauth_state)
      redirect_to calendar_path, alert: "Google OAuth state validation failed."
      return
    end

    tokens = Integrations::GoogleCalendar::OauthClient.new.exchange_code(code: params[:code])

    connection = current_account.google_calendar_connection || current_account.build_google_calendar_connection
    connection.assign_attributes(
      user: current_user,
      access_token: tokens.fetch("access_token"),
      refresh_token: tokens["refresh_token"].presence || connection.refresh_token,
      expires_at: Time.current + tokens.fetch("expires_in").to_i.seconds,
      sync_enabled: true,
      last_sync_error: nil,
      last_refreshed_at: Time.current
    )
    connection.save!

    redirect_to calendar_path, notice: "Google Calendar connected successfully."
  rescue StandardError => error
    redirect_to calendar_path, alert: "Google Calendar connection failed: #{error.message}"
  end

  def import_events
    from = params[:from].present? ? Time.zone.parse(params[:from]) : Time.current.beginning_of_month
    to = params[:to].present? ? Time.zone.parse(params[:to]) : Time.current.end_of_month

    imported_count = Integrations::GoogleCalendar::ImportEvents.call(account: current_account, from: from, to: to)
    redirect_to calendar_path, notice: "Imported #{imported_count} Google event(s)."
  rescue StandardError => error
    redirect_to calendar_path, alert: "Google import failed: #{error.message}"
  end

  def destroy
    connection = current_account.google_calendar_connection
    if connection.present?
      connection.update!(sync_enabled: false, access_token: nil, refresh_token: nil, expires_at: nil)
    end

    redirect_to calendar_path, notice: "Google Calendar disconnected."
  end

  private

  def ensure_google_calendar_sync_enabled!
    return if feature_enabled?(:google_calendar_sync)

    redirect_to calendar_path, alert: "Google Calendar sync is currently disabled."
  end
end