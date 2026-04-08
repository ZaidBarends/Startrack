class PublicContractsController < ApplicationController
  before_action :set_contract
  before_action :ensure_public_signing_enabled

  def show
    return unless otp_verified!

    mark_viewed!
  end

  def request_otp
    result = PublicAccess::Otp.issue(challengeable: @contract, recipient_email: params[:recipient_email])

    if result[:ok]
      track_business_event!(
        event_type: "public_access.otp_requested",
        entity: @contract,
        metadata: { resource: "contract", recipient_email: params[:recipient_email].to_s.downcase }
      )

      response.set_header("X-Debug-Otp", result[:code]) if Rails.env.test?
      redirect_to public_contract_path(@contract.share_token), notice: "Verification code sent."
    else
      redirect_to public_contract_path(@contract.share_token), alert: otp_issue_error_message(result)
    end
  end

  def verify_otp
    result = PublicAccess::Otp.verify(
      challengeable: @contract,
      recipient_email: params[:recipient_email],
      code: params[:otp_code]
    )

    if result[:ok]
      session[public_access_session_key] = result[:verified_until].to_i

      track_business_event!(
        event_type: "public_access.otp_verified",
        entity: @contract,
        metadata: { resource: "contract", recipient_email: params[:recipient_email].to_s.downcase }
      )

      redirect_to public_contract_path(@contract.share_token), notice: "Verification successful."
    else
      track_business_event!(
        event_type: "public_access.otp_failed",
        entity: @contract,
        metadata: {
          resource: "contract",
          reason: result[:reason],
          recipient_email: params[:recipient_email].to_s.downcase
        }
      )

      redirect_to public_contract_path(@contract.share_token), alert: otp_verify_error_message(result)
    end
  end

  def sign
    unless otp_verified!
      render plain: "Verification required.", status: :forbidden
      return
    end

    if @contract.signed?
      redirect_to public_contract_path(@contract.share_token), notice: "This contract has already been signed."
      return
    end

    mark_viewed!

    signer_name = sign_params[:signer_name]
    signer_email = sign_params[:signer_email]
    signer_signature = sign_params[:signer_signature]

    unless signer_name.present? && signer_email.present? && signer_signature.present?
      mark_viewed!
      flash.now[:alert] = "Please complete all signature fields before submitting."
      render :show, status: :unprocessable_entity
      return
    end

    @contract.assign_attributes(
      status: :signed,
      signed_at: Time.current,
      signer_name: signer_name,
      signer_email: signer_email,
      signer_signature: signer_signature,
      signed_ip: request.remote_ip,
      signed_user_agent: request.user_agent.presence || "Unknown"
    )

    if @contract.save
      track_business_event!(
        event_type: "contract.signed",
        entity: @contract,
        metadata: {
          title: @contract.title,
          signer_email: @contract.signer_email,
          signed_at: @contract.signed_at
        }
      )
      redirect_to public_contract_path(@contract.share_token), notice: "Contract signed successfully."
    else
      mark_viewed!
      flash.now[:alert] = @contract.errors.full_messages.to_sentence
      render :show, status: :unprocessable_entity
    end
  end

  private

  def set_contract
    @contract = Contract.includes(:account, :client, :project).find_by!(share_token: params[:share_token])
  end

  def ensure_public_signing_enabled
    return if feature_enabled?(:public_signing)

    render plain: "Public contract signing is currently unavailable.", status: :service_unavailable
  end

  def current_account
    @contract.account
  end

  def sign_params
    params.expect(contract: [:signer_name, :signer_email, :signer_signature])
  end

  def mark_viewed!
    return if @contract.signed? || @contract.declined? || @contract.expired?
    return if @contract.viewed_at.present?

    @contract.update!(
      status: (@contract.sent? ? :viewed : @contract.status),
      viewed_at: Time.current
    )

    track_business_event!(
      event_type: "contract.viewed",
      entity: @contract,
      metadata: {
        title: @contract.title,
        status: @contract.status
      }
    )
  end

  def otp_verified!
    return true unless feature_enabled?(:public_otp_verification)
    return true if verified_session_active?

    flash.now[:alert] = "Email verification is required to access this contract."
    @otp_required = true
    false
  end

  def verified_session_active?
    expiry = session[public_access_session_key].to_i
    expiry.positive? && Time.at(expiry) > Time.current
  end

  def public_access_session_key
    "public_access:Contract:#{@contract.id}"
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