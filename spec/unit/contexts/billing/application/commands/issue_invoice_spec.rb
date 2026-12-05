require "rails_helper"

require Rails.root.join("app/contexts/billing/application/commands/issue_invoice")

RSpec.describe Billing::Application::Commands::IssueInvoice do
  it "persists an invoice in billing and returns it" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Project Draft",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/draft.mov" },
      status: :placed
    )
    variant = create_offer_variant(name: "Highlight Reel", price_cents: 25_000)
    order.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 2,
      line_total_cents: 50_000
    )

    payment = Payments::Infrastructure::Persistence::Payment::PaymentRecord.create!(
      order_id: order.id,
      status: :succeeded,
      provider: "fake",
      idempotency_key: SecureRandom.uuid,
      amount_cents: 50_000,
      currency: "USD",
      provider_reference: "pay-123"
    )

    expect do
      @result = described_class.call(payment: payment)
    end.to change(Billing::Infrastructure::Persistence::Invoice::InvoiceRecord, :count).by(1)

    expect(@result).to be_success
    invoice = @result.data.fetch(:invoice)

    expect(invoice.number).to eq("INV-000000#{payment.id}")
    expect(invoice.tax_amount_cents).to eq(10_500)
    expect(invoice.status).to eq("issued")
    expect(invoice.billing_identity).to be_a(Billing::Domain::ValueObjects::BillingIdentity)
  end
end
