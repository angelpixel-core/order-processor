require "rails_helper"

RSpec.describe Notifications::Infrastructure::Persistence::NotificationRecord do
  it "is an ActiveRecord model" do
    expect(described_class.superclass).to eq(ApplicationRecord)
  end

  it "requires an order_id, account, kind, and body" do
    notification = described_class.new

    expect(notification).not_to be_valid
    expect(notification.errors[:order_id]).to be_present
    expect(notification.errors[:account]).to be_present
    expect(notification.errors[:kind]).to be_present
    expect(notification.errors[:body]).to be_present
  end

  it "uses the account recipient API" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "generic",
      status: :confirmed
    )

    with_pm_account = described_class.new(order_id: order.id, account: pm, kind: "project_created", body: "Order created")
    expect(with_pm_account).to be_valid
    expect(with_pm_account.recipient).to eq(pm)

    with_client_account = described_class.new(order_id: order.id, account: client, kind: "project_status_changed", body: "Order updated")
    expect(with_client_account).to be_valid
    expect(with_client_account.recipient).to eq(client)
  end

  it "defaults to unread and can be marked as read" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "generic",
      status: :confirmed
    )
    notification = described_class.create!(order_id: order.id, account: pm, kind: "project_created", body: "Order created")

    expect(described_class.unread).to include(notification)
    expect(described_class.read).not_to include(notification)

    notification.mark_as_read!

    expect(notification.read_at).to be_present
    expect(described_class.read).to include(notification)
    expect(described_class.unread).not_to include(notification)
  end

  it "broadcasts refreshes to the recipient stream" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "generic",
      status: :confirmed
    )

    expect(ActionCable.server).to receive(:broadcast).with(
      "client_notifications",
      hash_including(type: "notifications_updated", order_id: order.id, kind: "project_status_changed")
    )
    described_class.create!(order_id: order.id, account: client, kind: "project_status_changed", body: "Order updated")
  end
end
