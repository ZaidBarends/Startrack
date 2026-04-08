class SessionsController < ApplicationController
  layout "application"

  def new
    return unless current_user.present?

    redirect_to dashboard_path
  end

  def create
    email = params[:email].to_s.strip.downcase
    user = User.find_by(email: email)
    membership = user&.memberships&.active&.order(created_at: :asc)&.first

    if user&.active? && membership.present? && user.authenticate(params[:password].to_s)
      reset_session
      session[:user_id] = user.id
      session[:current_membership_id] = membership.id
      redirect_to dashboard_path, notice: "Signed in successfully."
    else
      flash.now[:alert] = "Invalid email or password."
      render :new, status: :unauthorized
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: "Signed out."
  end
end