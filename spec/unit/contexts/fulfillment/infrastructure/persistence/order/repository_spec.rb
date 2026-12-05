require "rails_helper"

RSpec.describe Fulfillment::Infrastructure::Persistence::Order::Repository do
  describe "#find_for_show" do
    it "loads the show associations" do
      order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
        owner: workspace_account(:client),
        participant: workspace_account(:pm),
        name: "Show me",
        vertical_key: "generic",
        status: :draft
      )

      found = described_class.new.find_for_show(order.id)

      expect(found).to eq(order)
      expect(found.association(:owner)).to be_loaded
      expect(found.association(:participant)).to be_loaded
      expect(found.association(:comments)).to be_loaded
      expect(found.association(:order_line_records)).to be_loaded
    end
  end

  describe "#find_for_edit" do
    it "loads the edit associations" do
      client = workspace_account(:client)
      order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
        owner: client,
        participant: workspace_account(:pm),
        name: "Edit me",
        vertical_key: "generic",
        status: :draft
      )

      found = described_class.new.find_for_edit(client, order.id)

      expect(found).to be_a(Ordering::Infrastructure::Persistence::Order::OrderRecord)
      expect(found.id).to eq(order.id)
      expect(found.association(:order_line_records)).to be_loaded
    end
  end

  describe "#find_for_workspace_action" do
    it "scopes to the participant workspace" do
      client = workspace_account(:client)
      pm = workspace_account(:pm)
      order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
        owner: client,
        participant: pm,
        name: "Workspace action",
        vertical_key: "generic",
        status: :draft
      )

      found = described_class.new.find_for_workspace_action(pm, order.id)

      expect(found).to be_a(Ordering::Infrastructure::Persistence::Order::OrderRecord)
      expect(found.id).to eq(order.id)
    end
  end

  describe "#find_or_create_draft_for_owner" do
    it "reuses the latest draft or creates one" do
      client = workspace_account(:client)
      pm = workspace_account(:pm)
      draft = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
        owner: client,
        participant: pm,
        vertical_key: "generic",
        status: :draft,
        name: "Draft"
      )

      repository = described_class.new

      found = repository.find_or_create_draft_for_owner(client, pm)

      expect(found).to be_a(Ordering::Infrastructure::Persistence::Order::OrderRecord)
      expect(found.id).to eq(draft.id)
      expect do
        repository.find_or_create_draft_for_owner(workspace_account(:client, email: "new-client@example.com"), pm)
      end.to change(Ordering::Infrastructure::Persistence::Order::OrderRecord, :count).by(1)
    end
  end

  describe "#replace_selections" do
    it "replaces all order selections" do
      order = Ordering::Infrastructure::Persistence::Order::OrderRecord.create!(
        owner: workspace_account(:client),
        participant: workspace_account(:pm),
        name: "Selections",
        vertical_key: "generic",
        status: :draft
      )
      first_variant = create_offer_variant(key: "first", name: "First", price_cents: 1000)
      second_variant = create_offer_variant(key: "second", name: "Second", price_cents: 2000)
      order.order_line_records.create!(
        offering_snapshot: { "offer_variant_id" => first_variant.id, "name" => first_variant.name, "price_cents" => first_variant.price_cents },
        quantity: 1,
        line_total_cents: first_variant.price_cents
      )

      described_class.new.replace_selections(order, [
        { offer_variant_id: second_variant.id, quantity: 3 }
      ])

      expect(order.order_line_records.reload.map { |line| [ line.offer_variant_id, line.quantity ] }).to contain_exactly([ second_variant.id, 3 ])
    end
  end
end
