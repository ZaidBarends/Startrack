class ContractsController < ApplicationController
  before_action :set_contract, only: [:show, :edit, :update, :destroy]
  before_action :set_contract_template_context, only: [:new, :edit, :create, :update]

  def index
    @contracts = current_account.contracts.includes(:client, :project, :contract_template).order(created_at: :desc)
  end

  def show
  end

  def new
    @contract = current_account.contracts.new(status: :draft, expires_at: Date.current + 14.days)
  end

  def create
    @contract = current_account.contracts.new(contract_params)
    apply_template_body(@contract)

    if @contract.save
      track_business_event!(
        event_type: "contract.created",
        entity: @contract,
        metadata: {
          title: @contract.title,
          status: @contract.status,
          expires_at: @contract.expires_at
        }
      )
      apply_soft_limit_warning!(:contracts_monthly)
      redirect_to @contract, notice: "Contract created successfully."
    else
      set_contract_template_context
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    @contract.assign_attributes(contract_params)
    apply_template_body(@contract)

    if @contract.save
      track_business_event!(
        event_type: "contract.updated",
        entity: @contract,
        metadata: {
          title: @contract.title,
          status: @contract.status,
          expires_at: @contract.expires_at
        }
      )
      redirect_to @contract, notice: "Contract updated successfully."
    else
      set_contract_template_context
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    deleted_contract_id = @contract.id
    deleted_contract_title = @contract.title

    @contract.destroy
    track_business_event!(
      event_type: "contract.deleted",
      metadata: {
        contract_id: deleted_contract_id,
        title: deleted_contract_title
      }
    )
    redirect_to contracts_path, notice: "Contract deleted successfully."
  end

  private

  def set_contract
    @contract = current_account.contracts.find(params[:id])
  end

  def contract_params
    params.expect(contract: [
      :client_id,
      :project_id,
      :contract_template_id,
      :title,
      :body,
      :status,
      :sent_at,
      :signed_at,
      :expires_at,
      :signer_name,
      :signer_email,
      :signer_signature
    ])
  end

  def apply_template_body(contract)
    source_body = contract.body.presence || contract.contract_template&.body
    return if source_body.blank?

    contract.body = Contracts::TemplateRenderer.call(contract: contract, content: source_body)
  end

  def set_contract_template_context
    @template_variables = Contracts::TemplateRenderer.placeholder_keys
    @template_preview = if @contract&.contract_template.present?
      Contracts::TemplateRenderer.call(contract: @contract, content: @contract.contract_template.body)
    end
  end
end
