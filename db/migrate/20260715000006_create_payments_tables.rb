# frozen_string_literal: true

class CreatePaymentsTables < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :order, null: false, foreign_key: true
      t.integer :amount_cents, null: false, default: 0
      t.string :currency, null: false, default: "USD"
      t.string :status, null: false, default: "pending"
      t.string :provider, null: false, default: "fake"
      t.string :idempotency_key, null: false
      t.string :provider_reference
      t.string :invoice_number
      t.datetime :invoice_generated_at
      t.datetime :invoice_emailed_at
      t.datetime :confirmed_at
      t.datetime :failed_at
      t.datetime :canceled_at

      t.timestamps

      t.index :idempotency_key, unique: true
      t.index :provider_reference, unique: true
      t.index :invoice_number, unique: true
      t.index %i[order_id status]
    end

    create_table :payment_attempts do |t|
      t.references :payment, null: false, foreign_key: true
      t.string :idempotency_key, null: false
      t.string :provider, null: false, default: "fake"
      t.string :provider_reference
      t.string :status, null: false, default: "pending"
      t.json :request_payload
      t.json :response_payload
      t.text :error_message

      t.timestamps

      t.index :idempotency_key, unique: true
      t.index :provider_reference, unique: true
      t.index %i[payment_id status]
    end

    create_table :payment_method_references do |t|
      t.references :payment, null: false, foreign_key: true, index: { unique: true }
      t.string :provider, null: false, default: "fake"
      t.string :method_type, null: false
      t.string :reference, null: false
      t.json :metadata

      t.timestamps

      t.index :reference, unique: true
      t.index %i[provider method_type]
    end

    create_table :refunds do |t|
      t.references :payment, null: false, foreign_key: true
      t.references :payment_method_reference, null: false, foreign_key: true
      t.integer :amount_cents, null: false, default: 0
      t.string :provider, null: false, default: "fake"
      t.string :provider_reference
      t.string :status, null: false, default: "pending"
      t.text :reason
      t.datetime :processed_at

      t.timestamps

      t.index :provider_reference, unique: true
      t.index %i[payment_id status]
      t.index %i[payment_method_reference_id status], name: :index_refunds_on_payment_method_reference_id_and_status
    end

    create_table :payment_webhook_events do |t|
      t.references :order, foreign_key: true
      t.references :payment, foreign_key: true
      t.string :provider, null: false
      t.string :provider_event_id, null: false
      t.string :event_type, null: false
      t.string :status, null: false, default: "received"
      t.json :payload, null: false
      t.string :signature
      t.datetime :received_at, null: false
      t.datetime :processed_at
      t.integer :processing_attempts_count, null: false, default: 0
      t.string :failure_reason_code
      t.datetime :last_attempted_at
      t.datetime :last_failure_at
      t.text :last_failure_message
      t.text :error_message

      t.timestamps

      t.index %i[provider provider_event_id], name: :index_payment_webhook_events_on_provider_and_event_id, unique: true
      t.index %i[payment_id provider_event_id], name: :index_payment_webhook_events_on_payment_and_provider_event_id, unique: true
      t.index %i[order_id status]
      t.index :provider
      t.index :status
      t.index :failure_reason_code
    end

    create_table :payment_webhook_event_attempts do |t|
      t.references :payment_webhook_event, null: false, foreign_key: true
      t.integer :attempt_number, null: false
      t.string :status, null: false, default: "started"
      t.datetime :started_at, null: false
      t.datetime :finished_at
      t.text :error_message

      t.timestamps

      t.index %i[payment_webhook_event_id attempt_number], name: :index_payment_webhook_event_attempts_on_event_and_number, unique: true
      t.index %i[payment_webhook_event_id status], name: :index_payment_webhook_event_attempts_on_event_and_status
    end

    create_table :payment_notification_intents do |t|
      t.references :order, null: false, foreign_key: true
      t.references :payment, null: false, foreign_key: true
      t.string :event_type, null: false
      t.string :from_status, null: false
      t.string :to_status, null: false
      t.string :status, null: false, default: "pending"
      t.json :payload, null: false
      t.integer :attempts_count, null: false, default: 0
      t.datetime :scheduled_at
      t.datetime :processed_at
      t.text :last_error

      t.timestamps

      t.index %i[payment_id event_type], name: :index_payment_notification_intents_on_payment_and_event_type, unique: true
      t.index %i[status scheduled_at]
    end

    create_table :payment_invoice_delivery_intents do |t|
      t.references :payment, null: false, foreign_key: true, index: { unique: true }
      t.string :status, null: false, default: "pending"
      t.integer :attempts_count, null: false, default: 0
      t.datetime :scheduled_at, null: false
      t.datetime :processed_at
      t.text :last_error

      t.timestamps
    end
  end
end
