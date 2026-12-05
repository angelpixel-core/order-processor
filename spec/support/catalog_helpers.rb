# frozen_string_literal: true

module CatalogTestHelpers
  def create_offer_variant(
    offer_key: "video_editing",
    offer_name: "Video Editing",
    vertical_key: "media_editing",
    item_type_key: "video_type",
    key: "highlight_reel",
    name: "Highlight Reel",
    description: "Short edit",
    price_cents: 25_000,
    metadata: { "output_format" => "mp4" }
  )
    offer = Catalog::Infrastructure::Persistence::OfferRecord.find_or_create_by!(key: offer_key) do |record|
      record.name = offer_name
      record.description = "#{offer_name} services"
      record.vertical_key = vertical_key
      record.active = true
    end

    item_type = Catalog::Infrastructure::Persistence::OfferItemTypeRecord.find_or_create_by!(key: item_type_key) do |record|
      record.name = item_type_key.humanize
      record.description = "Selectable component"
      record.input_kind = "selection"
      record.active = true
    end

    Catalog::Infrastructure::Persistence::OfferVariantRecord.find_or_create_by!(offer: offer, key: key) do |variant|
      variant.offer_item_type = item_type
      variant.name = name
      variant.description = description
      variant.price_cents = price_cents
      variant.metadata = metadata
      variant.active = true
    end
  end
end

RSpec.configure do |config|
  config.include CatalogTestHelpers
end
