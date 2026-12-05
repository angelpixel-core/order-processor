require "rails_helper"

def switch_workspace_to(mode)
  find(".account-menu-trigger").click
  click_button "Switch to #{mode}"
end

RSpec.describe "PM notifications", type: :system, js: true do
  include ActiveSupport::Testing::TimeHelpers

  before do
    driven_by :selenium_chrome_headless

    workspace_account(:client, name: "Default Client")
    workspace_account(:pm, name: "Default PM")
    create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    create_offer_variant(key: "social_cut", name: "Social Cut", price_cents: 15_000)
  end

  it "shows unread notifications and lets the pm acknowledge them" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Alpha", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/raw.mov" }, status: :confirmed)
    notification = Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Unread PM notification")
    Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Second unread notification")
    Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Third unread notification")

    visit orders_path

    switch_workspace_to("PM")
    find("#pm-notifications-dropdown button").click

    expect(page).to have_css("#pm-notifications-dropdown .dropdown-menu.show")
    expect(page).to have_css("#pm-notifications-panel")
    expect(page).to have_css(".pm-notification-row", text: "Unread PM notification")
    expect(page).to have_css(".pm-notification-row", text: "Second unread notification")

    within(first(".pm-notification-row", text: "Unread PM notification")) do
      click_link "Project Alpha"
    end

    expect(page).to have_current_path(order_path(project))
    expect(page).to have_content("ORDER DETAIL")
    expect(notification.reload.read_at).to be_present

    visit orders_path

    find("#pm-notifications-dropdown button").click

    within(first(".pm-notification-row", text: "Second unread notification")) do
      find("button[aria-label='Mark as read']").click
    end

    expect(page).to have_css("#pm-notifications-dropdown .dropdown-menu.show")
    expect(page).to have_no_css(".pm-notification-row", text: "Unread PM notification")
    expect(page).to have_no_css(".pm-notification-row", text: "Second unread notification")
    expect(page).to have_css(".pm-notification-row", text: "Third unread notification")

    expect(page).to have_current_path(orders_path)
    expect(page).to have_no_content("Unread PM notification")
    expect(notification.reload.read_at).to be_present
  end

  it "marks a pm toast as read when the order link is clicked" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Toast", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/toast.mov" }, status: :confirmed)
    notification = Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Unread PM notification")

    visit orders_path

    switch_workspace_to("PM")

    within(first("#pm-notifications-panel .pm-notification-toast")) do
      click_link "Project Toast"
    end

    expect(page).to have_current_path(order_path(project))
    expect(notification.reload.read_at).to be_present
  end

  it "updates pm workspace order actions without a full reload" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Beta", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/beta.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 2, line_total_cents: variant.price_cents * 2)
    Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment).update!(status: :succeeded)

    visit orders_path

    switch_workspace_to("PM")

    page.execute_script("window.__pmActionSentinel = 1")

    expect(page).to have_content("PM WORKSPACE")
    expect(page).to have_content("Default PM orders")
    expect(page).to have_no_content("CLIENT WORKSPACE")
    expect(page).to have_content("Created at")
    expect(page).to have_content("Total budget")
    expect(page).to have_css("table.workspace-orders-table")
    expect(page).to have_css("tbody#workspace-orders-table-body tr", text: "Project Beta")
    expect(page).to have_content("$500.00")
    expect(page).to have_button("Aceptar orden")
    expect(page).not_to have_button("Marcar como completado")

    click_button "Aceptar orden"

    expect(page.evaluate_script("window.__pmActionSentinel")).to eq(1)
    expect(page).to have_current_path(orders_path, ignore_query: false)
    expect(page).to have_css("tbody#workspace-orders-table-body tr", text: "Project Beta")
    expect(page).to have_content("EN PROGRESO")
    expect(page).to have_button("Marcar como completado")

    click_button "Marcar como completado"

    expect(page.evaluate_script("window.__pmActionSentinel")).to eq(1)
    expect(page).to have_current_path(orders_path, ignore_query: false)
    expect(page).to have_css("tbody#workspace-orders-table-body tr", text: "Project Beta")
    expect(page).to have_content("COMPLETADO")
    expect(page).not_to have_button("Aceptar orden")
    expect(page).not_to have_button("Marcar como completado")
  end

  it "keeps the current page when sorting the pm table" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")

    11.times do |index|
      travel_to (10 - index).minutes.ago do
        Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project #{index + 1}", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/#{index + 1}.mov" }, status: :placed)
      end
    end

    visit orders_path(page: 2)

    switch_workspace_to("PM")

    click_link "ID"

    expect(page).to have_current_path(orders_path(page: 2, sort: "id", direction: "desc"), ignore_query: false)
    expect(page).to have_css(".table-sort-link.is-active[aria-current='true']")
    expect(page).to have_css(".table-sort-link.is-active .table-sort-arrow.is-active", text: "↓")

    click_link "ID"

    expect(page).to have_current_path(orders_path(page: 2, sort: "id", direction: "asc"), ignore_query: false)
    expect(page).to have_css(".table-sort-link.is-active[aria-current='true']")
    expect(page).to have_css(".table-sort-link.is-active .table-sort-arrow.is-active", text: "↑")

    click_link "ID"

    expect(page).to have_current_path(orders_path(page: 2), ignore_query: false)
  end

  it "lets the pm navigate between order pages" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")

    11.times do |index|
      travel_to (10 - index).minutes.ago do
        Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project #{index + 1}", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/#{index + 1}.mov" }, status: :placed)
      end
    end

    visit orders_path

    switch_workspace_to("PM")

    expect(page).to have_css("nav[aria-label='Workspace orders pagination']")
    expect(page).to have_link("2")

    click_link "2"

    expect(page).to have_current_path(orders_path(page: 2, sort: "created_at", direction: "desc"), ignore_query: false)
    expect(page).to have_css("tbody#workspace-orders-table-body tr", text: "Project 1")
    expect(page).to have_no_css("tbody#workspace-orders-table-body tr", text: "Project 11")
  end
end

RSpec.describe "PM notifications realtime", type: :system, js: true do
  include ActiveJob::TestHelper

  before do
    driven_by :selenium_chrome_headless

    workspace_account(:client, name: "Default Client")
    workspace_account(:pm, name: "Default PM")
    create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
  end

  it "refreshes the inbox when a notification is created or acknowledged" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, vertical_key: "media_editing", status: :draft)
    notification_body = "Project Gamma submitted for review"
    highlight_reel = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")

    using_session(:pm) do
    visit orders_path
      switch_workspace_to("PM")

      find("#pm-notifications-dropdown button").click

      expect(page).to have_css("#pm-notifications-dropdown .dropdown-menu.show", visible: :visible)
      expect(page).to have_css('html[data-pm-workspace-notifications-connected="true"]')
      expect(page).to have_no_css(".pm-notification-item")
      expect(page).to have_css("table.workspace-orders-table")
      expect(page).to have_css("tbody#workspace-orders-table-body tr", text: "No orders yet.")
    end

    Thread.new do
      ActiveRecord::Base.connection_pool.with_connection do
        project.update!(name: "Project Gamma", custom_attributes: { "source_url" => "https://example.com/gamma.mov" })
        project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => highlight_reel.id, "name" => highlight_reel.name, "price_cents" => highlight_reel.price_cents }, quantity: 2, line_total_cents: highlight_reel.price_cents * 2)
        project.submit!
        Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: notification_body)
      end
    end.join

    using_session(:pm) do
      expect(page).to have_css(".pm-notification-item", text: notification_body)
      expect(page).to have_css("tbody#workspace-orders-table-body tr", text: "Project Gamma")
    end

    Thread.new do
      ActiveRecord::Base.connection_pool.with_connection do
        Notifications::Infrastructure::Persistence::NotificationRecord.find_by!(order_id: project.id, account_id: pm.id, body: notification_body).mark_as_read!
      end
    end.join

    using_session(:pm) do
      expect(page).to have_css("#pm-notifications-panel")
      expect(page).to have_no_css(".pm-notification-item", text: notification_body)
    end
  end
end
