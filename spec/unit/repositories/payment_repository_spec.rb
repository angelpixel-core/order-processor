require "rails_helper"

RSpec.describe Payments::Domain::Repositories::PaymentRepository do
  def build_payment(provider_reference: "fake-abc123")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: workspace_account(:client, name: "Client"),
      participant: workspace_account(:pm, name: "PM"),
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )

    Payments::Infrastructure::Persistence::Payment::PaymentRecord.create!(
      order_id: order.id,
      status: :processing,
      provider: "fake",
      idempotency_key: SecureRandom.uuid,
      amount_cents: 50_000,
      currency: "USD",
      provider_reference: provider_reference
    )
  end

  it "finds a payment by id" do
    payment = build_payment

    expect(described_class.find_by_id(payment.id).id).to eq(payment.id)
  end

  it "finds a payment by provider reference" do
    payment = build_payment

    expect(described_class.find_by_provider_reference(payment.provider_reference).id).to eq(payment.id)
  end
end
