require "rails_helper"

require Rails.root.join("app/contexts/billing/application/handlers/invoice_builder")

RSpec.describe Billing::Application::Handlers::InvoiceBuilder do
  it "builds a billed invoice document from a payment" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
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

    payment = Payments::Application::Commands::CreatePayment.call(order: order).data.fetch(:payment)
    payment.update!(status: :succeeded, confirmed_at: Time.current)

    invoice = described_class.call(payment: payment)

    expect(invoice).to be_a(Billing::Domain::Aggregates::Invoice)
    expect(invoice.number).to eq("INV-#{payment.id.to_s.rjust(7, '0')}")
    expect(invoice.filename).to eq("INV-#{payment.id.to_s.rjust(7, '0')}.html")
    expect(invoice.order_id).to eq(order.id)
    expect(invoice.order_name).to eq("Project Draft")
    expect(invoice.recipient_email).to eq("client@example.com")
    expect(invoice.lines.count).to eq(1)
    expect(invoice.lines.first.line_total_cents).to eq(50_000)
    expect(invoice.total_cents).to eq(50_000)
    expect(invoice.content_type).to eq("text/html")
    expect(invoice.content).to include("Invoice INV-#{payment.id.to_s.rjust(7, '0')}")
    expect(invoice.content).to include("Highlight Reel")
  end
end
