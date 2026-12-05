require "rails_helper"

RSpec.describe Ordering::Application::Commands::ProcessSubmission do
  it "rejects an order without selections" do
    client = workspace_account(:client, name: "Client")
    pm = workspace_account(:pm, name: "PM")
    order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
      owner: client,
      participant: pm,
      name: "Order",
      vertical_key: "generic",
      status: :placed
    )
    submission = Ordering::Application::DTOs::Submission.from_order(order, fulfillment_account: pm)

    result = described_class.call(submission: submission)

    expect(result).to be_failure
    expect(result.code).to eq(:invalid_record)
    expect(result.message).to eq("Submission requires at least one line item")
  end
end
