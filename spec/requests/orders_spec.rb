require "rails_helper"

RSpec.describe "Orders requests" do
  include ActiveSupport::Testing::TimeHelpers

  before do
    workspace_account(:client, name: "Default Client")
    workspace_account(:pm, name: "Default PM")
    create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    create_offer_variant(key: "social_cut", name: "Social Cut", price_cents: 15_000)
  end

  it "shows the order shell index" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Project Alpha",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :confirmed
    )
    Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Unread PM notification")
    Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Read PM notification", read_at: Time.current)

    get orders_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Default Client orders")
    expect(response.body).to include("Project Alpha")
    expect(response.body).to include("/orders")
    expect(response.body).to include("PM workspace")
    expect(response.body).to include("Unread notifications")
    expect(response.body).to include("Order update")
    expect(response.body).to include("Unread PM notification")
    expect(response.body).not_to include("Read PM notification")
  end

  it "creates a draft and redirects to edit" do
    get new_order_path

    draft = Ordering::Infrastructure::Persistence::Order::OrderRecord.order(:created_at).last

    expect(response).to redirect_to(edit_order_path(draft))
    expect(draft.status).to eq("draft")
  end

  it "redirects submitted orders away from the editor" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Pending", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/pending.mov" }, status: :placed)

    get edit_order_path(project)

    expect(response).to redirect_to(orders_path)
  end

  it "renders the draft editor" do
    draft = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), vertical_key: "media_editing", status: :draft)

    get edit_order_path(draft)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Back to orders")
    expect(response.body).to include("Resume draft")
    expect(response.body).to include("Review and pay")
    expect(response.body).not_to include("Project detail")
    expect(response.body).to include("Highlight Reel")
  end

  it "renders the order detail page" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Detail", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/detail.mov" }, status: :placed)

    get order_path(project)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Order detail")
    expect(response.body).to include("Back to orders")
    expect(response.body).to include("Cancelar orden")
    expect(response.body).not_to include("Aceptar orden")
  end

  it "hides cancel once the payment succeeded and shows refund request when enabled" do
    allow(ENV).to receive(:fetch).with("CLIENT_REFUND_REQUEST_ENABLED", "false").and_return("true")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Paid", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/paid.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    get order_path(project)

    expect(response.body).not_to include("Cancelar orden")
    expect(response.body).to include("Solicitar reembolso")
  end

  it "shows reopen for cancelled client orders" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Cancelled", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/cancelled.mov" }, status: :cancelled)

    get order_path(project)

    expect(response.body).to include("Retomar orden")
    expect(response.body).not_to include("Cancelar orden")
  end

  it "treats a cancel request as stale after payment succeeded" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Paid", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/paid.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    patch cancel_order_path(project)

    expect(response).to redirect_to(orders_path)
    expect(project.reload.status).to eq("placed")
  end

  it "reopens a cancelled order back to draft" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Cancelled", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/cancelled.mov" }, status: :cancelled)

    patch reopen_order_path(project)

    expect(response).to redirect_to(edit_order_path(project))
    expect(project.reload.status).to eq("draft")
  end

  it "shows the client refund request button when the feature flag is enabled" do
    allow(ENV).to receive(:fetch).with("CLIENT_REFUND_REQUEST_ENABLED", "false").and_return("true")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Refund", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/refund.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    get order_path(project)

    expect(response.body).to include("Solicitar reembolso")
  end

  it "accepts a paid pending order as the pm" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Pending", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/pending.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    patch accept_order_path(project)

    expect(response).to redirect_to(orders_path)

    project.reload
    expect(project.status).to eq("confirmed")
  end

  it "creates a refund request for a paid order" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Refund", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/refund.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    patch request_refund_order_path(project)

    expect(response).to redirect_to(orders_path)

    project.reload
    expect(project.refund_request_pending?).to be(true)
  end

  it "approves a pending refund request as the pm" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Refund", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/refund.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)
    Payments::Application::Commands::RequestRefund.call(payment: payment, amount_cents: payment.amount_cents)

    patch approve_refund_request_order_path(project)

    expect(response).to redirect_to(orders_path)
    expect(project.reload.refund_request_processed?).to be(true)
  end

  it "rejects a pending refund request as the pm" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Refund", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/refund.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)
    Payments::Application::Commands::RequestRefund.call(payment: payment, amount_cents: payment.amount_cents)

    patch reject_refund_request_order_path(project)

    expect(response).to redirect_to(orders_path)
    expect(project.reload.refund_request_failed?).to be(true)
  end

  it "completes an in-progress order as the pm" do
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Active", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/active.mov" }, status: :confirmed)

    patch complete_order_path(project)

    expect(response).to redirect_to(orders_path)

    project.reload
    expect(project.status).to eq("completed")
  end

  describe "POST /orders/:id/simulate_payment_webhook" do
    it "forbids webhook simulation when the feature flag is disabled" do
      project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/raw.mov" }, status: :placed)

      post simulate_payment_webhook_order_path(project)

      expect(response).to have_http_status(:forbidden)
    end

    it "simulates payment webhook when the feature is enabled" do
      project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/raw.mov" }, status: :placed)
      payment = Payments::Infrastructure::Persistence::Payment::PaymentRecord.create!(order_id: project.id, status: :processing, provider: "fake", idempotency_key: SecureRandom.uuid, amount_cents: 10_000, currency: "USD")

      allow(Features).to receive(:payment_simulation_devtool_enabled?).and_return(true)
      expect(Payments::Infrastructure::Outbound::Webhooks::WebhookSimulator).to receive(:call).and_return(Core::Result::Success.(data: {}))

      post simulate_payment_webhook_order_path(project)

      expect(response).to redirect_to(order_path(project))
      expect(flash[:notice]).to eq("Simulated Payment Succeeded.")
    end
  end
end
