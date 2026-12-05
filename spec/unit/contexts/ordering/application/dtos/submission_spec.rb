require "rails_helper"

RSpec.describe Ordering::Application::DTOs::Submission do
  it "derives order data from an OrderRecord" do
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
    order.order_line_records.create!(
      offering_snapshot: { "name" => "Highlight Reel", "price_cents" => 25_000 },
      quantity: 2,
      line_total_cents: 50_000
    )

    submission = described_class.from_order(order, fulfillment_account: pm)

    expect(submission.order).to eq(order)
    expect(submission.fulfillment_account).to eq(pm)
    expect(submission.customer_snapshot.name).to eq("Client")
    expect(submission.line_items.count).to eq(1)
    expect(submission.total_cents).to eq(50_000)
  end

  it "requires an order and fulfillment account" do
    expect do
      described_class.new(order: nil, fulfillment_account: nil)
    end.to raise_error(ArgumentError, /order is required/)
  end
end
