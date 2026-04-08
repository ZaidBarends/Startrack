class Rack::Attack
  Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

  throttle("web-admin/password/ip_email", limit: 5, period: 15.minutes) do |req|
    next unless req.post? && req.path == "/web-admin/session"

    login = begin
      req.params["login"].presence || req.params["email"].presence || req.params.dig("session", "login").presence || req.params.dig("session", "email")
    rescue StandardError
      ""
    end

    "#{req.ip}:#{login.to_s.strip.downcase}"
  end

  throttle("web-admin/password/ip", limit: 60, period: 1.minute) do |req|
    req.ip if req.post? && req.path == "/web-admin/session"
  end

  self.throttled_responder = lambda do |request|
    match_data = request.env["rack.attack.match_data"] || {}
    period = match_data[:period].to_i
    period = 60 if period <= 0
    now = match_data[:epoch_time].to_i
    retry_after = period - (now % period)

    [
      429,
      {
        "Content-Type" => "text/plain",
        "Retry-After" => retry_after.to_s
      },
      ["Too many password attempts. Please try again later."]
    ]
  end
end
