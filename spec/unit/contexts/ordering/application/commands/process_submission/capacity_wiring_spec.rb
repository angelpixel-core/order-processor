require "rails_helper"

RSpec.describe Ordering::Application::Commands::ProcessSubmission do
  it "returns failure when capacity reservation fails" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )
    variant = create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    order.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 1,
      line_total_cents: variant.price_cents
    )
    submission = Ordering::Application::DTOs::Submission.from_order(order, fulfillment_account: pm)

    availability = Catalog::Domain::ValueObjects::Availability.new(available: true)
    allow(Catalog::Domain::Policies::AvailabilityPolicy).to receive(:evaluate).and_return(availability)
    allow(Capacity::Application::Commands::ReserveCapacity).to receive(:call).and_return(
      Core::Result::Failure.(message: "Capacity exhausted", code: :capacity_unavailable)
    )

    result = described_class.call(submission: submission)

    expect(result).to be_failure
    expect(result.code).to eq(:capacity_unavailable)
    expect(result.message).to eq("Capacity exhausted")
  end
end
