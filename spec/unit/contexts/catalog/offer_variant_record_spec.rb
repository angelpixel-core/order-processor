require "rails_helper"

RSpec.describe Catalog::Infrastructure::Persistence::OfferVariantRecord do
  it "uses the catalog availability policy" do
    offer = Catalog::Infrastructure::Persistence::OfferRecord.create!(
      key: "test_offer_#{SecureRandom.hex(4)}",
      name: "Test Offer #{SecureRandom.hex(4)}",
      description: "Test offer",
      vertical_key: "generic"
    )
    item_type = Catalog::Infrastructure::Persistence::OfferItemTypeRecord.create!(
      key: "test_type_#{SecureRandom.hex(4)}",
      name: "Test Type #{SecureRandom.hex(4)}",
      description: "Test item type"
    )
    variant = described_class.create!(
      offer: offer,
      offer_item_type: item_type,
      key: "highlight_reel",
      name: "Highlight Reel",
      description: "Short edit",
      price_cents: 25_000,
      metadata: { "output_format" => "mp4" }
    )

    allow(Catalog::Domain::Policies::AvailabilityPolicy).to receive(:available?).with(variant).and_return(true)

    expect(variant.available?).to be(true)
  end
end
