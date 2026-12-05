require "rails_helper"

RSpec.describe Catalog::OfferCatalogPresenter do
  it "groups variants by offer and sorts them" do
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
    first = Catalog::Infrastructure::Persistence::OfferVariantRecord.create!(
      offer: offer,
      offer_item_type: item_type,
      key: "social_cut",
      name: "Social Cut",
      description: "Short-form edit",
      price_cents: 15_000,
      metadata: { "output_format" => "mp4" },
      position: 2
    )
    second = Catalog::Infrastructure::Persistence::OfferVariantRecord.create!(
      offer: offer,
      offer_item_type: item_type,
      key: "highlight_reel",
      name: "Highlight Reel",
      description: "Polished highlight package",
      price_cents: 25_000,
      metadata: { "output_format" => "mp4" },
      position: 1
    )

    presenter = described_class.new(variants: [ first, second ])

    expect(presenter.count).to eq(2)
    expect(presenter.groups.size).to eq(1)
    expect(presenter.groups.first.offer).to eq(offer)
    expect(presenter.groups.first.variants).to eq([ second, first ])
  end
end
