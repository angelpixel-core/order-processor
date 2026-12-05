require "rails_helper"

RSpec.describe Catalog::Domain::Repositories::OfferRepository do
  it "returns offer variants from the new catalog tables" do
    offer = Catalog::Infrastructure::Persistence::OfferRecord.create!(
      key: "offer_#{SecureRandom.hex(4)}",
      name: "Video Editing #{SecureRandom.hex(4)}",
      description: "Video editing services",
      vertical_key: "media_editing"
    )
    item_type = Catalog::Infrastructure::Persistence::OfferItemTypeRecord.create!(
      key: "type_#{SecureRandom.hex(4)}",
      name: "Video Type #{SecureRandom.hex(4)}",
      description: "Selectable video editing component",
      input_kind: "selection"
    )
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.create!(
      offer: offer,
      offer_item_type: item_type,
      key: "highlight_reel",
      name: "Highlight Reel",
      description: "Polished highlight package",
      price_cents: 25_000,
      metadata: { "output_format" => "mp4" }
    )

    expect(described_class.find_variant_by_id(variant.id)).to eq(variant)
    expect(described_class.all_variants).to include(variant)
    expect(described_class.find_offer_by_key(offer.key)).to eq(offer)
  end
end
