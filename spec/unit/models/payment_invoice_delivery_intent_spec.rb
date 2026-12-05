require "rails_helper"

RSpec.describe Payments::Infrastructure::Persistence::Payment::PaymentInvoiceDeliveryIntentRecord do
  it "enqueues the dispatch job after commit when created" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Order", vertical_key: "generic", status: :draft)
    payment = Payments::Infrastructure::Persistence::Payment::PaymentRecord.create!(
      order_id: order.id,
      status: :succeeded,
      provider: "fake",
      idempotency_key: SecureRandom.uuid,
      amount_cents: 20_000,
      currency: "USD",
      provider_reference: "inv-123"
    )

    intent = described_class.create!(payment: payment, status: :pending, scheduled_at: Time.current)

    expect(Billing::DispatchInvoiceJob).to receive(:perform_later).with(intent.id)

    intent.send(:enqueue_dispatch_job)
  end
end
