require "rails_helper"

RSpec.describe Ordering::Application::Commands::SubmitOrder do
  it "submits a draft order, creates a payment, and enqueues notification dispatch" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order Draft",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/draft.mov" },
      status: :draft
    )
    variant = create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    repository = Fulfillment::Infrastructure::Persistence::Order::Repository.new

    expect(Notifications::NotificationJob).to receive(:perform_later).with(order.id)

    result = described_class.call(
      order: order,
      participant: pm,
      attributes: { name: "Order Draft", custom_attributes: { "source_url" => "https://example.com/draft.mov" } },
      selections: [ { offer_variant_id: variant.id, quantity: 2 } ],
      repository: repository
    )

    expect(result).to be_success
    expect(order.reload.status).to eq("placed")
    expect(order.active_payment).to be_present
    expect(order.active_payment.amount_cents).to eq(50_000)
    expect(order.order_line_records.count).to eq(1)
  end

  it "returns a failure when there are no selections" do
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: workspace_account(:client, email: "client@example.com", name: "Client"),
      participant: workspace_account(:pm, email: "submission-failure-pm@example.com"),
      name: "Order Draft",
      vertical_key: "generic",
      status: :draft
    )
    repository = Fulfillment::Infrastructure::Persistence::Order::Repository.new

    result = described_class.call(
      order: order,
      participant: workspace_account(:pm, email: "pm@example.com", name: "PM"),
      attributes: { name: "Order Draft" },
      selections: [],
      repository: repository
    )

    expect(result).to be_failure
    expect(result.message).to eq("Add at least one item")
    expect(order.errors.full_messages).to include("Add at least one item")
  end
end
