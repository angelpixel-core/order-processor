require "rails_helper"

RSpec.describe Payments::Application::Commands::CreatePayment do
  it "creates an active payment and its first attempt" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )
    variant = create_offer_variant(name: "Highlight Reel", price_cents: 25_000)
    order.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 1,
      line_total_cents: variant.price_cents
    )

    result = described_class.(order: order)
    payment = result.data.fetch(:payment)

    expect(result).to be_success
    expect(payment).to be_active
    expect(payment.amount_cents).to eq(25_000)
    expect(payment.provider_reference).to eq("fake-#{payment.idempotency_key}")
    expect(payment.payment_attempts.count).to eq(1)
    expect(payment.payment_attempts.first.idempotency_key).to eq(payment.idempotency_key)
    expect(payment.payment_attempts.first.status).to eq("submitted")
    expect(payment.payment_attempts.first.request_payload["order_id"]).to eq(order.id)
  end

  it "reuses the existing active payment instead of creating a duplicate" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )
    variant = create_offer_variant(name: "Highlight Reel", price_cents: 25_000)
    order.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 1,
      line_total_cents: variant.price_cents
    )

    first_result = described_class.(order: order)
    first_payment = first_result.data.fetch(:payment)

    expect do
      second_result = described_class.(order: order)
      second_payment = second_result.data.fetch(:payment)
      expect(second_payment).to eq(first_payment)
    end.not_to change(Payments::Infrastructure::Persistence::Payment::PaymentRecord, :count)

    expect(first_result).to be_success
    expect(Payments::Infrastructure::Persistence::Payment::PaymentAttemptRecord.count).to eq(1)
  end

  it "returns a failure when the provider rejects the payment" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )

    allow(Payments::Infrastructure::Outbound::Gateways::Fake).to receive(:call).and_return(
      Core::Result::Failure.(message: "Rejected", code: :provider_rejected, data: { payment_id: 123 })
    )

    result = described_class.(order: order)

    expect(result).to be_failure
    expect(result.code).to eq(:provider_rejected)
    expect(result.message).to eq("Rejected")
  end

  it "uses the registered gateway for a non-default provider" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )
    variant = create_offer_variant(name: "Highlight Reel", price_cents: 25_000)
    order.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 1,
      line_total_cents: variant.price_cents
    )

    result = described_class.(order: order, provider: "stripe")
    payment = result.data.fetch(:payment)

    expect(result).to be_success
    expect(payment.provider).to eq("stripe")
    expect(payment.provider_reference).to start_with("stripe-")
  end

  it "refuses to create a new payment when a refund request is pending" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )
    variant = create_offer_variant(name: "Highlight Reel", price_cents: 25_000)
    order.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 1,
      line_total_cents: variant.price_cents
    )

    payment = described_class.(order: order).data.fetch(:payment)
    payment.update!(status: :succeeded)
    payment.refunds.create!(payment_method_reference: payment.payment_method_reference, provider: payment.provider, provider_reference: "refund-request-123", status: :pending, amount_cents: payment.amount_cents)

    result = described_class.(order: order)

    expect(result).to be_failure
    expect(result.code).to eq(:refund_request_pending)
  end
end
