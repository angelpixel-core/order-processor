# frozen_string_literal: true

module Catalog
  module Infrastructure
    module Persistence
      class OfferItemTypeAssignmentRecord < ApplicationRecord
        self.table_name = "offer_item_type_assignments"

        belongs_to :offer,
                   class_name: "Catalog::Infrastructure::Persistence::OfferRecord",
                   foreign_key: :offer_id,
                   inverse_of: :offer_item_type_assignments
        belongs_to :offer_item_type,
                   class_name: "Catalog::Infrastructure::Persistence::OfferItemTypeRecord",
                   foreign_key: :offer_item_type_id,
                   inverse_of: :offer_item_type_assignments

        validates :offer_id, uniqueness: { scope: :offer_item_type_id }
        validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
        validates :min_selections, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
        validates :max_selections, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
      end
    end
  end
end
