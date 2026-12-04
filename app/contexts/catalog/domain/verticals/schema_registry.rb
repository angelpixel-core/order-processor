# frozen_string_literal: true

module Catalog
  module Domain
    module Verticals
      class SchemaRegistry
        PRESETS = {
          "media_editing" => [
            {
              "key" => "source_url",
              "label" => "Source media URL",
              "type" => "url",
              "required" => true,
              "placeholder" => "https://...",
              "parser" => "media_url"
            },
            {
              "key" => "editing_instructions",
              "label" => "Editing instructions",
              "type" => "textarea",
              "required" => false,
              "placeholder" => "Describe pacing, aspect ratio, or specific cuts..."
            }
          ],
          "ecommerce" => [
            {
              "key" => "sku",
              "label" => "Product SKU",
              "type" => "text",
              "required" => true,
              "placeholder" => "SKU-001"
            },
            {
              "key" => "product_url",
              "label" => "Reference URL",
              "type" => "url",
              "required" => false,
              "placeholder" => "https://store.example.com/item"
            },
            {
              "key" => "notes",
              "label" => "Fulfillment notes",
              "type" => "textarea",
              "required" => false,
              "placeholder" => "Color, size, or packaging notes..."
            }
          ],
          "generic" => [
            {
              "key" => "notes",
              "label" => "Order notes",
              "type" => "textarea",
              "required" => false,
              "placeholder" => "Additional order details..."
            }
          ]
        }.freeze

        def self.schema_for(vertical_key: nil, offer: nil)
          if offer&.respond_to?(:input_schema) && offer.input_schema.present?
            return Array(offer.input_schema).map(&:stringify_keys)
          end

          key = (offer&.respond_to?(:vertical_key) ? offer.vertical_key : nil).presence || vertical_key.presence || "generic"
          PRESETS.fetch(key.to_s, PRESETS["generic"]).map(&:dup)
        end

        def self.supported_verticals
          PRESETS.keys
        end
      end
    end
  end
end
