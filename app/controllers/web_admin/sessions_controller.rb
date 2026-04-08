module WebAdmin
  class SessionsController < ApplicationController
    layout "application"

    def new
      return unless web_admin_signed_in?

      redirect_to web_admin_root_path
    end

    def create
      login = params[:login].presence || params[:email].presence || params.dig(:session, :login).presence || params.dig(:session, :email)
      normalized_login = login.to_s.strip.downcase
      user = User.find_by("LOWER(email) = :value OR LOWER(name) = :value", value: normalized_login)
      membership = user&.memberships&.active&.order(created_at: :asc)&.detect do |candidate|
        Authorization::Policy.allows_role?(membership: candidate, minimum_role: :admin)
      end

      if user&.active? && membership&.active? && Authorization::Policy.allows_role?(membership: membership, minimum_role: :admin) && user.authenticate(params[:password].to_s)
        reset_session
        session[:user_id] = user.id
        session[:web_admin_user_id] = user.id
        session[:current_membership_id] = membership.id

        track_business_event!(
          event_type: "web_admin.session.created",
          entity: user,
          metadata: { "email" => user.email }
        )

        redirect_to web_admin_root_path, notice: "Signed in to Web Admin."
      else
        response.set_header("X-Auth-Failure", "true")
        flash.now[:alert] = "Invalid email or password."
        render :new, status: :unauthorized
      end
    end

    def destroy
      if current_web_admin_user.present?
        track_business_event!(
          event_type: "web_admin.session.destroyed",
          entity: current_web_admin_user,
          metadata: { "email" => current_web_admin_user.email }
        )
      end

      reset_session
      redirect_to new_web_admin_session_path, notice: "Signed out from Web Admin."
    end
  end
end
