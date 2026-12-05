require "rails_helper"

RSpec.describe Notifications::Application::Notifications::OrderEventService do
  it "creates a notification and delivers emails to client and pm" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Project",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :confirmed
    )

    client_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    pm_mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_created).with(project, recipient_role: :client).and_return(client_mail)
    expect(Notifications::ProjectNotificationMailer).to receive(:project_created).with(project, recipient_role: :pm).and_return(pm_mail)

    expect do
      described_class.call(project: project, event_type: :project_created)
    end.to change(Notifications::Infrastructure::Persistence::NotificationRecord, :count).by(1)

    notification = Notifications::Infrastructure::Persistence::NotificationRecord.order(:created_at).last

    expect(notification.account).to eq(pm)
    expect(notification.kind).to eq("project_created")
    expect(notification.body).to include("submitted for review")
  end
end
