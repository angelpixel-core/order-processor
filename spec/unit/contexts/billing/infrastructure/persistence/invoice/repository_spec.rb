require "rails_helper"

RSpec.describe Billing::Infrastructure::Persistence::Invoice::Repository do
  it "saves and finds invoices" do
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
    payment = Payments::Infrastructure::Persistence::Payment::PaymentRecord.create!(
      order_id: order.id,
      status: :succeeded,
      provider: "fake",
      idempotency_key: SecureRandom.uuid,
      amount_cents: 50_000,
      currency: "USD",
      provider_reference: "pay-123"
    )

    invoice = Billing::Application::Commands::IssueInvoice.call(payment: payment).data.fetch(:invoice)
    repository = described_class.new

    expect(repository.find_by_number(invoice.number).number).to eq(invoice.number)
    expect(repository.find_by_id(invoice.id).number).to eq(invoice.number)
  end
end
