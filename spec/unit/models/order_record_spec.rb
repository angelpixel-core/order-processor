require "rails_helper"

RSpec.describe Ordering::Infrastructure::Persistence::Order::OrderRecord do
  it "belongs to an owner and participant and starts as draft" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = described_class.create!(owner: client, participant: pm, status: :draft)

    expect(order.status).to eq("draft")
    expect(order.owner).to eq(client)
    expect(order.participant).to eq(pm)
    expect(order.owner_account_id).to eq(client.id)
    expect(order.participant_account_id).to eq(pm.id)
  end

  it "requires name and vertical required custom_attributes once submitted" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = described_class.new(owner: client, participant: pm, vertical_key: "media_editing", status: :draft)

    expect(order).to be_valid

    order.status = :placed

    expect(order).not_to be_valid
    expect(order.errors[:name]).to be_present
    expect(order.errors[:base]).to include(a_string_including("Source media URL"))
  end

  it "validates ecommerce vertical without media_metadata" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = described_class.new(
      owner: client,
      participant: pm,
      name: "Sneaker Order",
      vertical_key: "ecommerce",
      status: :placed,
      custom_attributes: { "sku" => "SHOE-42" }
    )

    expect(order).to be_valid
    expect(order.custom_attributes["media_metadata"]).to be_nil
  end

  it "derives media metadata for recognized urls on media_editing vertical" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = described_class.create!(
      owner: client,
      participant: pm,
      vertical_key: "media_editing",
      status: :draft,
      custom_attributes: { "source_url" => "https://www.youtube.com/watch?v=dQw4w9WgXcQ" }
    )

    expect(order.raw_footage_metadata_hash).to include(
      "provider" => "youtube",
      "video_id" => "dQw4w9WgXcQ"
    )
    expect(order.raw_footage_previewable?).to be(true)
  end

  it "moves through the order lifecycle" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = described_class.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "generic",
      status: :draft
    )

    order.submit!
    expect(order.status).to eq("placed")

    order.accept!
    expect(order.status).to eq("confirmed")

    order.complete!
    expect(order.status).to eq("completed")
  end

  it "sums the order budget from order_lines" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = described_class.create!(owner: client, participant: pm, name: "Order", vertical_key: "generic", status: :draft)
    order.order_line_records.create!(
      offering_snapshot: { "name" => "Item A", "price_cents" => 15_000 },
      quantity: 2,
      line_total_cents: 30_000
    )

    summarized = described_class.for_budget_summary.find(order.id)
    expect(summarized.total_budget_cents).to eq(30_000)
  end
end
