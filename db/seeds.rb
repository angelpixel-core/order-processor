# frozen_string_literal: true

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# --- Phase 1: Identity & Multi-Tenancy ---

tenant = Identity::Domain::Aggregates::Tenant.find_or_create_by!(slug: "default") do |t|
  t.name = "Default Platform Tenant"
end

organization = Identity::Domain::Aggregates::Organization.find_or_create_by!(slug: "default-org", tenant_id: tenant.id) do |o|
  o.name = "Default Organization"
end

pm_email = ENV.fetch("DEFAULT_PM_WORKSPACE_EMAIL", "pm@example.com")
pm_user = Identity::Domain::Aggregates::User.find_or_create_by!(email: pm_email) do |u|
  u.name = "Default Operator"
  u.notification_settings = {}
end

pm_account = Identity::Domain::Aggregates::Account.find_or_create_by!(email: pm_email, role: "pm") do |a|
  a.name = pm_user.name
  a.organization_id = organization.id
end

Identity::Domain::Aggregates::Membership.find_or_create_by!(user_id: pm_user.id, account_id: pm_account.id) do |m|
  m.role = "pm"
end

client_email = ENV.fetch("DEFAULT_CLIENT_WORKSPACE_EMAIL", "client@example.com")
client_user = Identity::Domain::Aggregates::User.find_or_create_by!(email: client_email) do |u|
  u.name = "Default Customer"
  u.notification_settings = {}
end

client_account = Identity::Domain::Aggregates::Account.find_or_create_by!(email: client_email, role: "client") do |a|
  a.name = client_user.name
  a.organization_id = organization.id
end

Identity::Domain::Aggregates::Membership.find_or_create_by!(user_id: client_user.id, account_id: client_account.id) do |m|
  m.role = "client"
end

# --- Phase 2: Sample Data (Draft Order) ---

Ordering::Infrastructure::Persistence::Order::OrderRecord.find_or_create_by!(
  owner_account_id: client_account.id,
  participant_account_id: pm_account.id,
  name: "Seed Order"
) do |order|
  order.vertical_key = "media_editing"
  order.custom_attributes = {
    "source_url" => "https://example.com/raw-footage.mov",
    "editing_instructions" => "Sample draft order"
  }
  order.status = "draft"
end
