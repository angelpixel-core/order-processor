# frozen_string_literal: true

module Catalog
  module Infrastructure
    module Persistence
      class OfferRecord < ApplicationRecord
        self.table_name = "offers"

        has_many :offer_item_type_assignments,
                 class_name: "Catalog::Infrastructure::Persistence::OfferItemTypeAssignmentRecord",
                 foreign_key: :offer_id,
                 dependent: :destroy,
                 inverse_of: :offer
        has_many :offer_item_types, through: :offer_item_type_assignments
        has_many :offer_variants,
                 class_name: "Catalog::Infrastructure::Persistence::OfferVariantRecord",
                 foreign_key: :offer_id,
                 dependent: :destroy,
                 inverse_of: :offer

        validates :key, presence: true, uniqueness: true
        validates :name, presence: true, uniqueness: true
        validates :description, presence: true
        validates :vertical_key, presence: true

        scope :active, -> { where(active: true) }
      end
    end
  end
end
