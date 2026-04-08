class PublicInvoicesController < ApplicationController
  before_action :set_invoice

  def show
    return unless otp_verified!

    @invoice.mark_viewed!
    track_business_event!(
      event_type: "invoice.viewed",
      entity: @invoice,
      metadata: {
        number: @invoice.number,
        status: @invoice.status
      }
    )
  end

  def request_otp
    result = PublicAccess::Otp.issue(challengeable: @invoice, recipient_email: params[:recipient_email])

    if result[:ok]
      track_business_event!(
        event_type: "public_access.otp_requested",
        entity: @invoice,
        metadata: { resource: "invoice", recipient_email: params[:recipient_email].to_s.downcase }
      )

      response.set_header("X-Debug-Otp", result[:code]) if Rails.env.test?
      redirect_to public_invoice_path(@invoice.public_token), notice: "Verification code sent."
    else
      redirect_to public_invoice_path(@invoice.public_token), alert: otp_issue_error_message(result)
    end
  end

  def verify_otp
    result = PublicAccess::Otp.verify(
      challengeable: @invoice,
      recipient_email: params[:recipient_email],
      code: params[:otp_code]
    )

    if result[:ok]
      session[public_access_session_key] = result[:verified_until].to_i

      track_business_event!(
        event_type: "public_access.otp_verified",
        entity: @invoice,
        metadata: { resource: "invoice", recipient_email: params[:recipient_email].to_s.downcase }
      )

      redirect_to public_invoice_path(@invoice.public_token), notice: "Verification successful."
    else
      track_business_event!(
        event_type: "public_access.otp_failed",
        entity: @invoice,
        metadata: {
          resource: "invoice",
          reason: result[:reason],
          recipient_email: params[:recipient_email].to_s.downcase
        }
      )

      redirect_to public_invoice_path(@invoice.public_token), alert: otp_verify_error_message(result)
    end
  end

  private

  def set_invoice
    @invoice = Invoice.includes(:account, :client, :invoice_line_items).find_by!(public_token: params[:public_token])
  end

  def current_account
    @invoice.account
  end

  def otp_verified!
    return true unless feature_enabled?(:public_otp_verification)
    return true if verified_session_active?

    flash.now[:alert] = "Email verification is required to view this invoice."
    @otp_required = true
    false
  end

  def verified_session_active?
    expiry = session[public_access_session_key].to_i
    expiry.positive? && Time.at(expiry) > Time.current
  end

  def public_access_session_key
    "public_access:Invoice:#{@invoice.id}"
  end

  def otp_issue_error_message(result)
    return "Please enter a recipient email." if result[:reason] == :missing_email
    return "Please wait before requesting another code." if result[:reason] == :cooldown

    "Unable to issue verification code."
  end

  def otp_verify_error_message(result)
    case result[:reason]
    when :missing_email
      "Please enter the same email used for verification."
    when :missing_challenge
      "No verification challenge found. Request a new code."
    when :already_used
      "This code has already been used. Request a new one."
    when :expired
      "Verification code expired. Request a new one."
    when :locked
      "Too many invalid attempts. Request a new code."
    else
      "Invalid verification code."
    end
  end
end