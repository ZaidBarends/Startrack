module SameAccountAssociations
  extend ActiveSupport::Concern

  class_methods do
    def validates_same_account_for(*associations)
      associations.each do |association|
        validate do
          parent = public_send(association)
          next if parent.blank? || account_id.blank?

          next if parent.account_id == account_id

          errors.add(association, "must belong to the same account")
        end
      end
    end
  end
end
