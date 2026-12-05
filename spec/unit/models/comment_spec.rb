require "rails_helper"

RSpec.describe Ordering::Infrastructure::Persistence::Order::CommentRecord do
  it "requires an order_record, an author account, and a body" do
    comment = described_class.new

    expect(comment).not_to be_valid
    expect(comment.errors[:order_record]).to be_present
    expect(comment.errors[:author_account]).to be_present
    expect(comment.errors[:body]).to be_present
  end

  it "broadcasts order comment refreshes after create" do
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
      "order_comments_#{order.id}",
      hash_including(
        type: "comments_updated",
        comment_count: 1,
        comment_html: a_string_including("Hello")
      )
    )
    described_class.create!(order_record: order, author_account: client, body: "Hello")
  end
end
