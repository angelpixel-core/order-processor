require "rails_helper"

RSpec.describe "Orders requests (detailed)" do
  include ActiveSupport::Testing::TimeHelpers

  before do
    workspace_account(:client, name: "Default Client")
    workspace_account(:pm, name: "Default PM")
    create_offer_variant(key: "highlight_reel", name: "Highlight Reel", price_cents: 25_000)
    create_offer_variant(key: "social_cut", name: "Social Cut", price_cents: 15_000)
  end

  it "shows the client order index" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Alpha", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/raw.mov" }, status: :confirmed)
    Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: find_workspace_account(:pm, email: "pm@example.com"), vertical_key: "media_editing", status: :draft)
    Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Unread PM notification")
    Notifications::Infrastructure::Persistence::NotificationRecord.create!(order_id: project.id, account: pm, kind: "project_created", body: "Read PM notification", read_at: Time.current)

    get orders_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Default Client orders")
    expect(response.body).to include("Project Alpha")
    expect(response.body).to include("Borrador")
    expect(response.body).to include("Reanudar")
    expect(response.body).to include("PM workspace")
    expect(response.body).to include("Unread notifications")
    expect(response.body).to include("Unread PM notification")
    expect(response.body).not_to include("Read PM notification")
  end

  it "keeps the customer-facing order flow intact during the order rename" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Alpha", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/raw.mov" }, status: :draft)

    get orders_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Default Client orders")
    expect(response.body).to include("New Order")

    get new_order_path
    expect(response).to redirect_to(edit_order_path(Ordering::Infrastructure::Persistence::Order::OrderRecord.order(:created_at).last))

    get edit_order_path(project)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Resume draft")

    get order_path(project)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Order detail")
    expect(response.body).to include("Project Alpha")
  end

  it "shows the pm order table sorted by creation date" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    highlight_reel = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    social_cut = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Social Cut")
    cookies[:workspace_role] = "pm"

    travel_to 2.days.ago do
      older_project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Older Project", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/older.mov" }, status: :placed)
      older_project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => highlight_reel.id, "name" => highlight_reel.name, "price_cents" => highlight_reel.price_cents }, quantity: 1, line_total_cents: highlight_reel.price_cents)
    end

    travel_to 1.day.ago do
      newer_project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Newer Project", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/newer.mov" }, status: :confirmed)
      newer_project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => social_cut.id, "name" => social_cut.name, "price_cents" => social_cut.price_cents }, quantity: 2, line_total_cents: social_cut.price_cents * 2)
    end

    get orders_path

    workspace_table_body = response.body[/<tbody id="workspace-orders-table-body">.*?<\/tbody>/m]

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ID")
    expect(response.body).to include("Created at")
    expect(response.body).to include("Total budget")
    expect(response.body).to include("$250.00")
    expect(response.body).to include("$300.00")
    expect(workspace_table_body.index("Newer Project")).to be < workspace_table_body.index("Older Project")
  ensure
    travel_back
  end

  it "shows pm table sort links" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    cookies[:workspace_role] = "pm"

    Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Alpha", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/alpha.mov" }, status: :placed)

    get orders_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ID")
    expect(response.body).to include("Created at")
    expect(response.body).to include("Total budget")
    expect(response.body).to include("table-sort-link is-active")
    expect(response.body).to include("sort=id")
    expect(response.body).to include("direction=desc")
    expect(response.body).to include("sort=created_at")
    expect(response.body).to include("sort=total_budget")
  end

  it "keeps the page when generating pm table sort links" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    cookies[:workspace_role] = "pm"

    11.times do |index|
      Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project #{index + 1}", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/#{index + 1}.mov" }, status: :placed)
    end

    get orders_path(page: 2)

    expect(response.body).to include("page=2")
    expect(response.body).to include("sort=id")
    expect(response.body).to include("sort=created_at")
    expect(response.body).to include("sort=total_budget")
    expect(response.body).to include("direction=desc")
  end

  it "shows pm pagination links and loads the second page" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    cookies[:workspace_role] = "pm"

    11.times do |index|
      travel_to (10 - index).minutes.ago do
        Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project #{index + 1}", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/#{index + 1}.mov" }, status: :placed)
      end
    end

    get orders_path(page: 2)

    workspace_table_body = response.body[/<tbody id="workspace-orders-table-body">.*?<\/tbody>/m]

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Workspace orders pagination")
    expect(response.body).to include("Prev")
    expect(response.body).to include("1")
    expect(response.body).to include("2")
    expect(response.body).to include("Next")
    expect(workspace_table_body).to include("Project 1")
    expect(workspace_table_body).not_to include("Project 11")
  ensure
    travel_back
  end

  it "shows a pm order detail page" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    cookies[:workspace_role] = "pm"
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Alpha", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/raw.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    get order_path(project)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Order detail")
    expect(response.body).to include("Project Alpha")
    expect(response.body).to include("Aceptar orden")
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
    expect(response.body).to include("Resume draft")
    expect(response.body).to include("Video Editing")
    expect(response.body).to include("Highlight Reel")
    expect(response.body).to include('name="project[name]"')
    expect(response.body).to include('name="project[custom_attributes][source_url]"')
    expect(response.body).to include('name="project[selections_json]"')
    expect(response.body).to include('name="project[finalize]"')
  end

  it "autosaves a draft and keeps it in draft status" do
    draft = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), vertical_key: "media_editing", status: :draft)

    patch order_path(draft), params: {
      project: {
        name: "Project Beta",
        custom_attributes: { source_url: "https://example.com/beta.mov" },
        finalize: "0",
        selections_json: [
          { offer_variant_id: Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel").id, quantity: 2 },
          { offer_variant_id: Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Social Cut").id, quantity: 1 }
        ].to_json
      }
    }

    expect(response).to have_http_status(:no_content)

    draft.reload

    expect(draft.status).to eq("draft")
    expect(draft.name).to eq("Project Beta")
    expect(draft.order_line_records.count).to eq(2)
  end

  it "finalizes a draft with selections" do
    draft = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), vertical_key: "media_editing", status: :draft)

    expect do
      patch order_path(draft), params: {
        project: {
          name: "Project Gamma",
          custom_attributes: { source_url: "https://example.com/gamma.mov" },
          finalize: "1",
          selections_json: [
            { offer_variant_id: Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel").id, quantity: 2 }
          ].to_json
        }
      }
    end.to have_enqueued_job(Notifications::NotificationJob).with(draft.id)

    expect(response).to redirect_to(orders_path)

    draft.reload
    expect(draft.status).to eq("placed")
    expect(draft.participant.email).to eq("pm@example.com")
    expect(draft.order_line_records.count).to eq(1)
    expect(draft.payments.count).to eq(1)
    expect(draft.active_payment).to be_present
    expect(draft.active_payment.amount_cents).to eq(50_000)
    expect(draft.active_payment.payment_attempts.count).to eq(1)
  end

  it "accepts a pending order as the pm" do
    cookies[:workspace_role] = "pm"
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

  it "accepts a pending order asynchronously" do
    cookies[:workspace_role] = "pm"
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Async", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/async.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    patch accept_order_path(project), headers: { "X-Workspace-Async-Action" => "1" }

    expect(response).to have_http_status(:ok)
    payload = JSON.parse(response.body)

    expect(payload["order_id"]).to eq(project.id)
    expect(payload["status_badge_text"]).to eq("En progreso")
    expect(payload["status_badge_class"]).to eq("text-bg-info")
    expect(payload["action_cell_html"]).to include("Marcar como completado")

    project.reload
    expect(project.status).to eq("confirmed")
  end

  it "rejects stale asynchronous pm row actions" do
    cookies[:workspace_role] = "pm"
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Async Stale", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/stale.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    patch accept_order_path(project), headers: { "X-Workspace-Async-Action" => "1" }
    patch accept_order_path(project), headers: { "X-Workspace-Async-Action" => "1" }

    expect(response).to have_http_status(:conflict)
    expect(project.reload.status).to eq("confirmed")
  end

  it "completes an in-progress order as the pm" do
    cookies[:workspace_role] = "pm"
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Active", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/active.mov" }, status: :confirmed)

    patch complete_order_path(project)

    expect(response).to redirect_to(orders_path)

    project.reload
    expect(project.status).to eq("completed")
  end

  it "creates a client notification when a pending order is accepted" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    cookies[:workspace_role] = "pm"
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Client Update", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/client-update.mov" }, status: :placed)
    variant = Catalog::Infrastructure::Persistence::OfferVariantRecord.find_by!(name: "Highlight Reel")
    project.order_line_records.create!(offering_snapshot: { "offer_variant_id" => variant.id, "name" => variant.name, "price_cents" => variant.price_cents }, quantity: 1, line_total_cents: variant.price_cents)
    payment = Payments::Application::Commands::CreatePayment.call(order: project).data.fetch(:payment)
    payment.update!(status: :succeeded)

    expect do
      patch accept_order_path(project)
    end.to change(Notifications::Infrastructure::Persistence::NotificationRecord, :count).by(1)

    notification = Notifications::Infrastructure::Persistence::NotificationRecord.order(:created_at).last

    expect(notification.account).to eq(client)
    expect(notification.kind).to eq("project_accepted")
    expect(notification.body).to include("accepted and is now in progress")
  end

  it "creates a client notification when an in-progress order is completed" do
    client = find_workspace_account(:client, email: "client@example.com")
    pm = find_workspace_account(:pm, email: "pm@example.com")
    cookies[:workspace_role] = "pm"
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: client, participant: pm, name: "Project Client Complete", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/client-complete.mov" }, status: :confirmed)

    expect do
      patch complete_order_path(project)
    end.to change(Notifications::Infrastructure::Persistence::NotificationRecord, :count).by(1)

    notification = Notifications::Infrastructure::Persistence::NotificationRecord.order(:created_at).last

    expect(notification.account).to eq(client)
    expect(notification.kind).to eq("project_completed")
    expect(notification.body).to include("has been completed")
  end

  it "completes an in-progress order asynchronously" do
    cookies[:workspace_role] = "pm"
    project = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), name: "Project Async Complete", vertical_key: "media_editing", custom_attributes: { "source_url" => "https://example.com/complete.mov" }, status: :confirmed)

    patch complete_order_path(project), headers: { "X-Workspace-Async-Action" => "1" }

    expect(response).to have_http_status(:ok)
    payload = JSON.parse(response.body)

    expect(payload["order_id"]).to eq(project.id)
    expect(payload["status_badge_text"]).to eq("Completado")
    expect(payload["status_badge_class"]).to eq("text-bg-success")
    expect(payload["action_cell_html"]).to include("d-inline-flex flex-wrap gap-2 justify-content-end")

    project.reload
    expect(project.status).to eq("completed")
  end

  it "rejects finalization without selections" do
    draft = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(owner: find_workspace_account(:client, email: "client@example.com"), participant: find_workspace_account(:pm, email: "pm@example.com"), vertical_key: "media_editing", status: :draft)

    patch order_path(draft), params: {
      project: {
        name: "Project Gamma",
        custom_attributes: { source_url: "https://example.com/gamma.mov" },
        finalize: "1",
        selections_json: "[]"
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Add at least one item")
  end
end
