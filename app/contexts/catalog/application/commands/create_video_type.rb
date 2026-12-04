# frozen_string_literal: true

module Catalog
  module Application
    module Commands
      class CreateVideoType
        def self.call(attrs:)
          new(attrs:).call
        end

        def initialize(attrs:)
          @attrs = attrs.to_h.symbolize_keys
        end

        def call
          offer = Catalog::Infrastructure::Persistence::OfferRecord.active.order(:id).first
          item_type = offer&.offer_item_types&.active&.order(:id)&.first
          return Core::Result::Failure.(message: "No active offer or item type available", code: :missing_offer) unless offer && item_type

          output_format = attrs.delete(:output_format)
          metadata = attrs.delete(:metadata) || {}
          metadata = metadata.merge("output_format" => output_format) if output_format.present?

          variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.create!(
            attrs.merge(
              offer: offer,
              offer_item_type: item_type,
              key: attrs[:key].presence || attrs[:name].to_s.parameterize(separator: "_"),
              metadata: metadata
            )
          )
          Core::Result::Success.(data: { video_type: variant })
        rescue ActiveRecord::RecordInvalid => e
          Core::Result::Failure.(message: e.message, code: :invalid_record)
        end

        private

        attr_reader :attrs
      end
    end
  end
end
