class RegistrationsController < ApplicationController
  layout "application"

  def new
    @user = User.new
  end

  def create
    account = Account.create!(
      name: params[:account_name].presence || "#{user_params[:name]} Workspace",
      slug: SecureRandom.hex(6),
      plan: :free,
      status: :active
    )

    @user = User.new(user_params.merge(account: account, role: :owner, status: :active))

    if @user.save
      membership = @user.memberships.find_by!(account: account)
      session[:user_id] = @user.id
      session[:current_membership_id] = membership.id
      redirect_to dashboard_path, notice: "Welcome to Startrack."
    else
      account.destroy
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.expect(user: [:name, :email, :password, :password_confirmation])
  end
end