class ContractTemplate < ApplicationRecord
  belongs_to :account
  has_many :contracts, dependent: :nullify

  validates :name, :body, presence: true
end
