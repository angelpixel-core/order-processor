# frozen_string_literal: true

module Catalog
  module Infrastructure
    module Persistence
      class OfferVariantRecord < ApplicationRecord
        self.table_name = "offer_variants"

        belongs_to :offer,
                   class_name: "Catalog::Infrastructure::Persistence::OfferRecord",
                   foreign_key: :offer_id,
                   inverse_of: :offer_variants
        belongs_to :offer_item_type,
                   class_name: "Catalog::Infrastructure::Persistence::OfferItemTypeRecord",
                   foreign_key: :offer_item_type_id,
                   inverse_of: :offer_variants

        validates :key, presence: true, uniqueness: { scope: :offer_id }
        validates :name, presence: true
        validates :description, presence: true
        validates :price_cents, numericality: { greater_than_or_equal_to: 0, only_integer: true }

        scope :active, -> { where(active: true) }

        def available?
          Catalog::Domain::Policies::AvailabilityPolicy.available?(self)
        end

        def output_format
          (metadata || {})["output_format"]
        end
      end
    end
  end
end
