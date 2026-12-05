require "rails_helper"

RSpec.describe Ordering::Application::Queries::ListingQuery do
  include ActiveSupport::Testing::TimeHelpers

  before do
    @client_email = "client-#{SecureRandom.hex(4)}@example.com"
    @pm_email = "pm-#{SecureRandom.hex(4)}@example.com"

    workspace_account(:client, email: @client_email, name: "Default Client")
    workspace_account(:pm, email: @pm_email, name: "Default PM")
  end

  it "orders by newest first by default" do
    client = find_workspace_account(:client, email: @client_email)
    pm = find_workspace_account(:pm, email: @pm_email)

    travel_to 2.days.ago do
      Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Older Order", vertical_key: "generic", status: :placed)
    end

    travel_to 1.day.ago do
      Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Newer Order", vertical_key: "generic", status: :confirmed)
    end

    names = described_class.new(ActionController::Parameters.new({})).call.map(&:name)

    expect(names).to eq([ "Newer Order", "Older Order" ])
  ensure
    travel_back
  end

  it "orders created_at ascending when requested" do
    client = find_workspace_account(:client, email: @client_email)
    pm = find_workspace_account(:pm, email: @pm_email)

    travel_to 2.days.ago do
      Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Older Order", vertical_key: "generic", status: :placed)
    end

    travel_to 1.day.ago do
      Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Newer Order", vertical_key: "generic", status: :confirmed)
    end

    names = described_class.new(ActionController::Parameters.new(sort: "created_at", direction: "asc")).call.map(&:name)

    expect(names).to eq([ "Older Order", "Newer Order" ])
  ensure
    travel_back
  end

  it "orders by total budget when requested" do
    client = find_workspace_account(:client, email: @client_email)
    pm = find_workspace_account(:pm, email: @pm_email)

    low_budget = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Low Budget", vertical_key: "generic", status: :placed)
    low_budget.order_line_records.create!(offering_snapshot: { "name" => "Social Cut", "price_cents" => 15_000 }, quantity: 1, line_total_cents: 15_000)

    high_budget = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "High Budget", vertical_key: "generic", status: :placed)
    high_budget.order_line_records.create!(offering_snapshot: { "name" => "Highlight Reel", "price_cents" => 25_000 }, quantity: 3, line_total_cents: 75_000)

    names = described_class.new(ActionController::Parameters.new(sort: "total_budget")).call.map(&:name)

    expect(names).to eq([ "High Budget", "Low Budget" ])
  end

  it "paginates ten records per page by default" do
    client = find_workspace_account(:client, email: @client_email)
    pm = find_workspace_account(:pm, email: @pm_email)

    11.times do |index|
      Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Order #{index + 1}", vertical_key: "generic", status: :placed)
    end

    first_page = described_class.new(ActionController::Parameters.new(page: 1)).call
    second_page = described_class.new(ActionController::Parameters.new(page: 2)).call

    expect(first_page.to_a.size).to eq(10)
    expect(second_page.to_a.size).to eq(1)
  end

  it "whitelists sorting params and normalizes the page" do
    query = described_class.new(ActionController::Parameters.new(sort: "name", direction: "sideways", page: "0"))

    expect(query.sort).to be_nil
    expect(query.direction).to be_nil
    expect(query.page).to eq(1)
  end
end
