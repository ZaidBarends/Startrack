module PublicAccess
  class Otp < ApplicationService
    TTL = 10.minutes
    VERIFIED_TTL = 30.minutes
    COOLDOWN = 60.seconds
    MAX_ATTEMPTS = 5

    class << self
      def issue(challengeable:, recipient_email:)
        normalized_email = normalize_email(recipient_email)
        return { ok: false, reason: :missing_email } if normalized_email.blank?

        latest = latest_challenge(challengeable: challengeable, recipient_email: normalized_email)
        if latest.present? && latest.last_sent_at >= COOLDOWN.ago && latest.consumed_at.nil?
          return { ok: false, reason: :cooldown, retry_at: latest.last_sent_at + COOLDOWN }
        end

        code = format("%06d", SecureRandom.random_number(1_000_000))
        challenge = PublicAccessChallenge.create!(
          account: challengeable.account,
          challengeable: challengeable,
          recipient_email: normalized_email,
          code_digest: digest(code),
          attempts_count: 0,
          last_sent_at: Time.current,
          expires_at: Time.current + TTL
        )

        { ok: true, challenge: challenge, code: code }
      end

      def verify(challengeable:, recipient_email:, code:)
        normalized_email = normalize_email(recipient_email)
        return { ok: false, reason: :missing_email } if normalized_email.blank?

        challenge = latest_challenge(challengeable: challengeable, recipient_email: normalized_email)
        return { ok: false, reason: :missing_challenge } if challenge.blank?
        return { ok: false, reason: :already_used } if challenge.consumed_at.present?
        return { ok: false, reason: :expired } if challenge.expires_at <= Time.current
        return { ok: false, reason: :locked } if challenge.attempts_count >= MAX_ATTEMPTS

        if secure_match?(challenge.code_digest, digest(code.to_s.strip))
          challenge.update!(consumed_at: Time.current)
          { ok: true, verified_until: Time.current + VERIFIED_TTL }
        else
          challenge.increment!(:attempts_count)
          { ok: false, reason: :invalid_code, attempts_remaining: [MAX_ATTEMPTS - challenge.attempts_count, 0].max }
        end
      end

      private

      def latest_challenge(challengeable:, recipient_email:)
        PublicAccessChallenge.where(
          challengeable: challengeable,
          recipient_email: recipient_email
        ).recent_first.first
      end

      def normalize_email(value)
        value.to_s.strip.downcase
      end

      def digest(code)
        Digest::SHA256.hexdigest("#{Rails.application.secret_key_base}:#{code}")
      end

      def secure_match?(left, right)
        return false if left.blank? || right.blank? || left.bytesize != right.bytesize

        ActiveSupport::SecurityUtils.secure_compare(left, right)
      end
    end
  end
end
