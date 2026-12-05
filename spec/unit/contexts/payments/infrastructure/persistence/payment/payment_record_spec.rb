require "rails_helper"

RSpec.describe Payments::Infrastructure::Persistence::Payment::PaymentRecord do
  it "is an ActiveRecord model mapping to the payments table" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "raw_footage_url" => "https://example.com/raw.mov" },
      status: :draft
    )

    record = described_class.create!(
      order_id: order.id,
      status: :succeeded,
      provider: "fake",
      idempotency_key: SecureRandom.uuid,
      amount_cents: 20_000,
      currency: "USD",
      provider_reference: "rec-123"
    )

    expect(record).to be_persisted
    expect(record.order_id).to eq(order.id)
    expect(record.status).to eq("succeeded")
    expect(record.succeeded?).to be(true)
  end
end
