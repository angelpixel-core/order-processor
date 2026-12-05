require "rails_helper"

RSpec.describe "Payment modal card flip", type: :system, js: true do
  before do
    driven_by :selenium_chrome_headless

    workspace_account(:client, name: "Default Client")
    workspace_account(:pm, name: "Default PM")
    create_offer_variant(name: "Highlight Reel", price_cents: 25_000)
  end

  it "flips the card when the cvc control is used and supports keyboard tab navigation" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, vertical_key: "media_editing", status: :draft)

    visit edit_order_path(project)

    fill_in "Name", with: "Project Card"
    fill_in "Source media URL", with: "https://example.com/raw.mov"
    click_button "Add"

    click_button "Review and pay"

    expect(page).to have_css(".payment-card-shell", visible: :all)
    expect(page).to have_no_css(".payment-card-shell.is-flipped", visible: :all)

    # Click chip flips card to back
    click_button "Enter card security code"

    expect(page).to have_css(".payment-card-shell.is-flipped", visible: :all)
    expect(page).to have_field("CVC", with: "")

    # Click card back flips back to front
    find("[data-order-form-target='paymentCardBack']").click

    expect(page).to have_no_css(".payment-card-shell.is-flipped", visible: :all)

    # Type Visa card number -> checks brand badge detection
    find("#payment-card-number", visible: :all).set("4242424242424242")
    expect(page).to have_css("[data-order-form-target='paymentCardBrandBadge']", text: "VISA", visible: :all)

    # Tab navigation: Expiry Tab flips to CVC
    find("#payment-card-expiry", visible: :all).send_keys(:tab)
    expect(page).to have_css(".payment-card-shell.is-flipped", visible: :all)
  end
end
