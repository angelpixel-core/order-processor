require "rails_helper"

RSpec.describe Fulfillment::Application::Services::ActionService do
  def build_order(owner:, participant:, name: "Order", status: :placed, with_line: false)
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: owner,
      participant: participant,
      name: name,
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/pending.mov" },
      status: status
    )
    if with_line
      variant = create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
      order.order_line_records.create!(
        offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
        quantity: 1,
        line_total_cents: variant.price_cents
      )
    end
    order
  end

  it "accepts a pending order, marks unread pm notifications as read, and creates a client notification" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    project = build_order(owner: client, participant: pm, name: "Order Pending", status: :placed, with_line: true)
    payment = Payments::Application::Commands::CreatePayment.call(project: project).data.fetch(:payment)
    payment.update!(status: :succeeded)
    unread_notification = Notifications::Infrastructure::Persistence::NotificationRecord.create!(
      order_id: project.id,
      account: pm,
      kind: "project_created",
      body: "Unread PM notification"
    )

    client_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    pm_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_accepted).with(project, recipient_role: :client).and_return(client_mail)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_accepted).with(project, recipient_role: :pm).and_return(pm_mail)

    result = described_class.call(project: project, event: :accept)

    expect(result).to be_success
    expect(result.data.fetch(:broadcast_refresh)).to be(true)
    expect(project.reload.status).to eq("confirmed")
    expect(unread_notification.reload.read_at).to be_present
    expect(Notifications::Infrastructure::Persistence::NotificationRecord.where(order_id: project.id, kind: "project_accepted")).to exist
  end

  it "cancels an unpaid pending order and creates a client notification" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    project = build_order(owner: client, participant: pm, name: "Order Pending", status: :placed)

    client_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    pm_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_cancelled).with(project, recipient_role: :client).and_return(client_mail)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_cancelled).with(project, recipient_role: :pm).and_return(pm_mail)

    result = described_class.call(project: project, event: :cancel)

    expect(result).to be_success
    expect(project.reload.status).to eq("cancelled")
    expect(Notifications::Infrastructure::Persistence::NotificationRecord.where(order_id: project.id, kind: "project_cancelled")).to exist
  end

  it "reopens a cancelled order back to draft and notifies the pm" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    project = build_order(owner: client, participant: pm, name: "Order Cancelled", status: :cancelled)

    client_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    pm_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_reopened).with(project, recipient_role: :client).and_return(client_mail)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_reopened).with(project, recipient_role: :pm).and_return(pm_mail)

    result = described_class.call(project: project, event: :reopen)

    expect(result).to be_success
    expect(project.reload.status).to eq("draft")
    expect(Notifications::Infrastructure::Persistence::NotificationRecord.where(order_id: project.id, kind: "project_reopened")).to exist
  end

  it "completes an in-progress order and creates a client notification" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    project = build_order(owner: client, participant: pm, name: "Order Active", status: :confirmed)

    client_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    pm_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_completed).with(project, recipient_role: :client).and_return(client_mail)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_completed).with(project, recipient_role: :pm).and_return(pm_mail)

    result = described_class.call(project: project, event: :complete)

    expect(result).to be_success
    expect(result.data.fetch(:broadcast_refresh)).to be(false)
    expect(project.reload.status).to eq("completed")
    expect(Notifications::Infrastructure::Persistence::NotificationRecord.where(order_id: project.id, kind: "project_completed")).to exist
  end

  it "creates a pending refund request for a paid order" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    project = build_order(owner: client, participant: pm, name: "Order Active", status: :confirmed, with_line: true)

    payment = Payments::Application::Commands::CreatePayment.call(project: project).data.fetch(:payment)
    payment.update!(status: :succeeded)
    allow(Notifications::ProjectNotificationMailer).to receive(:project_refund_requested).and_return(instance_double(ActionMailer::MessageDelivery, deliver_now: true))

    result = described_class.call(project: project, event: :request_refund)

    expect(result).to be_success
    expect(result.data.fetch(:broadcast_refresh)).to be(false)
    expect(project.reload.refund_request_pending?).to be(true)
    expect(payment.refunds.pending.count).to eq(1)
    expect(Notifications::Infrastructure::Persistence::NotificationRecord.where(order_id: project.id, kind: "project_refund_requested")).to exist
  end

  it "approves a pending refund request" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    project = build_order(owner: client, participant: pm, name: "Order Active", status: :confirmed, with_line: true)

    payment = Payments::Application::Commands::CreatePayment.call(project: project).data.fetch(:payment)
    payment.update!(status: :succeeded)
    Payments::Application::Commands::RequestRefund.call(payment: payment, amount_cents: payment.amount_cents)

    result = described_class.call(project: project, event: :approve_refund_request)

    expect(result).to be_success
    expect(project.reload.refund_request_processing?).to be(true)
    expect(Notifications::Infrastructure::Persistence::NotificationRecord.where(order_id: project.id, kind: "project_refund_processing")).to exist
  end

  it "rejects a pending refund request" do
    client = workspace_account(:client, email: "client@example.com", name: "Client")
    pm = workspace_account(:pm, email: "pm@example.com", name: "PM")
    project = build_order(owner: client, participant: pm, name: "Order Active", status: :confirmed, with_line: true)

    payment = Payments::Application::Commands::CreatePayment.call(project: project).data.fetch(:payment)
    payment.update!(status: :succeeded)
    Payments::Application::Commands::RequestRefund.call(payment: payment, amount_cents: payment.amount_cents)

    result = described_class.call(project: project, event: :reject_refund_request)

    expect(result).to be_success
    expect(project.reload.refund_request_failed?).to be(true)
    expect(Notifications::Infrastructure::Persistence::NotificationRecord.where(order_id: project.id, kind: "project_refund_rejected")).to exist
  end

  it "returns a failure for stale actions" do
    project = build_order(
      owner: workspace_account(:client, email: "client@example.com", name: "Client"),
      participant: workspace_account(:pm, email: "pm@example.com", name: "PM"),
      name: "Order Draft",
      status: :draft
    )

    result = described_class.call(project: project, event: :complete)

    expect(result).to be_failure
    expect(result.code).to eq(:invalid_transition)
  end
end
