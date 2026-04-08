class Contract < ApplicationRecord
  include SameAccountAssociations

  belongs_to :account
  belongs_to :client
  belongs_to :project, optional: true
  belongs_to :contract_template, optional: true

  enum :status, {
    draft: "draft",
    sent: "sent",
    viewed: "viewed",
    signed: "signed",
    declined: "declined",
    expired: "expired"
  }, default: :draft

  before_validation :assign_share_token, on: :create

  validates :title, :share_token, presence: true
  validates :share_token, uniqueness: true
  validates :signer_name, :signer_email, :signer_signature, presence: true, if: :signed?
  validates_same_account_for :client, :project, :contract_template

  private

  def assign_share_token
    self.share_token ||= SecureRandom.hex(16)
  end
end
