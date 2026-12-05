require "rails_helper"

RSpec.describe Ordering::Application::Commands::ProcessSubmission do
  it "enqueues invoice and notification jobs from the success checkpoint" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )
    variant = create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    project.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 1,
      line_total_cents: variant.price_cents
    )

    submission = Ordering::Application::DTOs::Submission.from_order(project, fulfillment_account: pm)
    payment = instance_double(Payments::Domain::Aggregates::Payment, id: 789, active?: true)
    payment_result = Core::Result::Success.(data: { payment: payment })
    reservation = instance_double("CapacityReservation", order_id: project.id)
    reserve_result = Core::Result::Success.(data: { reservation: reservation })
    commit_result = Core::Result::Success.(data: { reservation: reservation })
    reserve_command = instance_double("ReserveCapacity")
    commit_command = instance_double("CommitCapacity")
    release_command = instance_double("ReleaseCapacity")
    payment_command = instance_double("PaymentCommand")

    expect(reserve_command).to receive(:call).with(order_id: project.id, units: 1).and_return(reserve_result)
    expect(payment_command).to receive(:call).and_return(payment_result)
    expect(commit_command).to receive(:call).with(order_id: project.id).and_return(commit_result)
    expect(release_command).not_to receive(:call)
    expect(Billing::GenerateInvoiceJob).to receive(:perform_later).with(payment.id)
    expect(Notifications::NotificationJob).to receive(:perform_later).with(project.id)

    result = described_class.call(
      submission: submission,
      payment_command: payment_command,
      capacity_reserve_command: reserve_command,
      capacity_commit_command: commit_command,
      capacity_release_command: release_command
    )

    expect(result).to be_success
  end

  it "does not enqueue follow-up jobs when the checkpoint fails" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :placed
    )
    variant = create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    project.order_line_records.create!(
      offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents },
      quantity: 1,
      line_total_cents: variant.price_cents
    )

    submission = Ordering::Application::DTOs::Submission.from_order(project, fulfillment_account: pm)
    payment = instance_double(Payments::Domain::Aggregates::Payment, id: 790, active?: false)
    payment_result = Core::Result::Success.(data: { payment: payment })
    reservation = instance_double("CapacityReservation", order_id: project.id)
    reserve_result = Core::Result::Success.(data: { reservation: reservation })
    reserve_command = instance_double("ReserveCapacity")
    commit_command = instance_double("CommitCapacity")
    release_command = instance_double("ReleaseCapacity")
    payment_command = instance_double("PaymentCommand")

    expect(reserve_command).to receive(:call).with(order_id: project.id, units: 1).and_return(reserve_result)
    expect(payment_command).to receive(:call).and_return(payment_result)
    expect(commit_command).not_to receive(:call)
    expect(release_command).to receive(:call).with(order_id: project.id)
    expect(Billing::GenerateInvoiceJob).not_to receive(:perform_later)
    expect(Notifications::NotificationJob).not_to receive(:perform_later)

    result = described_class.call(
      submission: submission,
      payment_command: payment_command,
      capacity_reserve_command: reserve_command,
      capacity_commit_command: commit_command,
      capacity_release_command: release_command
    )

    expect(result).to be_failure
  end
end
