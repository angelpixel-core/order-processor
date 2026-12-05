# frozen_string_literal: true

module Catalog
  module Infrastructure
    module Persistence
      class OfferItemTypeRecord < ApplicationRecord
        self.table_name = "offer_item_types"

        has_many :offer_item_type_assignments,
                 class_name: "Catalog::Infrastructure::Persistence::OfferItemTypeAssignmentRecord",
                 foreign_key: :offer_item_type_id,
                 dependent: :destroy,
                 inverse_of: :offer_item_type
        has_many :offers, through: :offer_item_type_assignments
        has_many :offer_variants,
                 class_name: "Catalog::Infrastructure::Persistence::OfferVariantRecord",
                 foreign_key: :offer_item_type_id,
                 dependent: :nullify,
                 inverse_of: :offer_item_type

        validates :key, presence: true, uniqueness: true
        validates :name, presence: true, uniqueness: true
        validates :description, presence: true
        validates :input_kind, presence: true

        scope :active, -> { where(active: true) }
      end
    end
  end
end
