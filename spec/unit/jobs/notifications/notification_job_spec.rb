require "rails_helper"

RSpec.describe Notifications::NotificationJob do
  it "delegates to the order notification service" do
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: workspace_account(:client, name: "Client"),
      participant: workspace_account(:pm, name: "PM"),
      name: "Project",
      vertical_key: "media_editing",
      custom_attributes: { "source_url" => "https://example.com/raw.mov" },
      status: :confirmed
    )

    service = instance_double(Notifications::Application::Notifications::OrderEventService)
    expect(Notifications::Application::Notifications::OrderEventService).to receive(:call).with(project: order, event_type: :project_created).and_return(service)

    described_class.perform_now(order.id)
  end
end
