class ClientsController < ApplicationController
  before_action :set_client, only: [:show, :edit, :update, :destroy]

  def index
    @clients = current_account.clients.order(:name)
  end

  def show
  end

  def new
    @client = current_account.clients.new(status: "active")
  end

  def create
    @client = current_account.clients.new(client_params)

    if @client.save
      track_business_event!(
        event_type: "client.created",
        entity: @client,
        metadata: {
          name: @client.name,
          status: @client.status
        }
      )
      apply_soft_limit_warning!(:clients_total)
      redirect_to @client, notice: "Client created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @client.update(client_params)
      track_business_event!(
        event_type: "client.updated",
        entity: @client,
        metadata: {
          name: @client.name,
          status: @client.status
        }
      )
      redirect_to @client, notice: "Client updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    deleted_client_id = @client.id
    deleted_client_name = @client.name

    @client.destroy
    track_business_event!(
      event_type: "client.deleted",
      metadata: {
        client_id: deleted_client_id,
        name: deleted_client_name
      }
    )
    redirect_to clients_path, notice: "Client deleted successfully."
  end

  private

  def set_client
    @client = current_account.clients.find(params[:id])
  end

  def client_params
    params.expect(client: [:name, :company_name, :email, :phone, :category, :status, :notes])
  end
end
