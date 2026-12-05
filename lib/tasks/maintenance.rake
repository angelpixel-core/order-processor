namespace :maintenance do
  desc "Reset order-owned data and workspace fixtures while keeping catalog offers"
  task reset_order_data: :environment do
    reset_order_data!
  end
end

def reset_order_data!
  dry_run = ActiveModel::Type::Boolean.new.cast(ENV["DRY_RUN"])
  confirm = ENV["CONFIRM"].to_s.upcase == "YES"

  tables = [
    [ "payment_webhook_event_attempts", Payments::Domain::Entities::PaymentWebhookEventAttempt ],
    [ "payment_notification_intents", Payments::Domain::Entities::PaymentNotificationIntent ],
    [ "payment_attempts", Payments::Domain::Entities::PaymentAttempt ],
    [ "payment_webhook_events", Payments::Domain::Entities::PaymentWebhookEvent ],
    [ "comments", Ordering::Infrastructure::Persistence::Order::CommentRecord ],
    [ "notifications", Notifications::Infrastructure::Persistence::NotificationRecord ],
    [ "order_lines", Ordering::Infrastructure::Persistence::Order::OrderLineRecord ],
    [ "capacity_reservations", reset_data_model("capacity_reservations") ],
    [ "payments", Payments::Domain::Aggregates::Payment ],
    [ "orders", Ordering::Infrastructure::Persistence::Order::OrderRecord ]
  ]

  puts "Order data reset plan:"
  tables.each do |table_name, model|
    puts "- #{table_name}: #{model.unscoped.count} rows"
  end

  if dry_run
    puts "Dry run only. Re-run with CONFIRM=YES to delete the rows above."
    return
  end

  unless confirm
    abort "Refusing to delete data without CONFIRM=YES. Run again with DRY_RUN=1 first."
  end

  ApplicationRecord.transaction do
    ApplicationRecord.connection.disable_referential_integrity do
      tables.each do |table_name, model|
        deleted = model.unscoped.delete_all
        puts "Deleted #{deleted} rows from #{table_name}"
      end
    end
  end

  puts "Order data reset complete. Order data and demo workspace records were removed; catalog offers were preserved."
end

def reset_data_model(table_name)
  @reset_data_models ||= {}
  @reset_data_models[table_name] ||= Class.new(ApplicationRecord) { self.table_name = table_name }
end
