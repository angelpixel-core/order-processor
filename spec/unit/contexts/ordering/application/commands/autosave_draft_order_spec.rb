require "rails_helper"

require Rails.root.join("app/contexts/ordering/application/commands/autosave_draft_order")

RSpec.describe Ordering::Application::Commands::AutosaveDraftOrder do
  it "updates the draft order and syncs selections" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, vertical_key: "media_editing", status: :draft)
    highlight_reel = create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    social_cut = create_offer_variant(key: "social_cut", name: "Social Cut", price_cents: 15_000)
    repository = Fulfillment::Infrastructure::Persistence::Order::Repository.new

    result = described_class.call(
      order: order,
      participant: pm,
      attributes: { name: "Order Beta", custom_attributes: { "source_url" => "https://example.com/beta.mov" } },
      selections: [
        { offer_variant_id: highlight_reel.id, quantity: 2 },
        { offer_variant_id: social_cut.id, quantity: 1 }
      ],
      repository: repository
    )

    expect(result).to be_success
    expect(order.reload.status).to eq("draft")
    expect(order.name).to eq("Order Beta")
    expect(order.participant).to eq(pm)
    expect(order.order_line_records.count).to eq(2)
  end

  it "returns a failure when the order is invalid" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, vertical_key: "media_editing", status: :draft)
    repository = Fulfillment::Infrastructure::Persistence::Order::Repository.new

    allow(order).to receive(:save!).and_raise(ActiveRecord::RecordInvalid.new(order))

    result = described_class.call(
      order: order,
      participant: pm,
      attributes: { name: "Order Beta", custom_attributes: { "source_url" => "https://example.com/beta.mov" } },
      selections: [],
      repository: repository
    )

    expect(result).to be_failure
    expect(result.code).to eq(:invalid_record)
  end
end
