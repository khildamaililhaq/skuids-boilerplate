# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_05_10_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "areas", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "is_active", default: false
    t.string "name"
    t.integer "sales_target", default: 0, null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id"], name: "index_areas_on_tenant_id"
  end

  create_table "assignments", force: :cascade do |t|
    t.bigint "area_id", null: false
    t.integer "assignment_order", default: 0, null: false
    t.string "assignment_type", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.bigint "created_by_id"
    t.datetime "expired_at"
    t.decimal "lat", precision: 10, scale: 6
    t.decimal "long", precision: 10, scale: 6
    t.text "notes"
    t.bigint "outlet_id", null: false
    t.date "scheduled_date"
    t.string "status", default: "pending", null: false
    t.bigint "tenant_id", null: false
    t.string "unfinish_reason"
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.datetime "visited_at"
    t.decimal "visited_lat", precision: 10, scale: 6
    t.decimal "visited_long", precision: 10, scale: 6
    t.index ["area_id", "assignment_order"], name: "idx_assignments_area_order"
    t.index ["assignment_type"], name: "index_assignments_on_assignment_type"
    t.index ["outlet_id", "assignment_type"], name: "idx_assignments_one_active_per_outlet_type", unique: true, where: "((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('in_progress'::character varying)::text]))"
    t.index ["outlet_id", "visited_at"], name: "index_assignments_on_outlet_id_and_visited_at"
    t.index ["scheduled_date"], name: "index_assignments_on_scheduled_date"
    t.index ["status", "expired_at"], name: "idx_assignments_status_expired"
    t.index ["tenant_id", "visited_at"], name: "index_assignments_on_tenant_id_and_visited_at"
    t.index ["user_id", "status"], name: "index_assignments_on_user_id_and_status"
  end

  create_table "cart_items", force: :cascade do |t|
    t.bigint "cart_id", null: false
    t.datetime "created_at", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", default: 1, null: false
    t.decimal "unit_price", precision: 15, scale: 2, null: false
    t.datetime "updated_at", null: false
    t.index ["cart_id", "product_id"], name: "index_cart_items_on_cart_id_and_product_id", unique: true
    t.index ["cart_id"], name: "index_cart_items_on_cart_id"
    t.index ["product_id"], name: "index_cart_items_on_product_id"
  end

  create_table "carts", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_carts_on_user_id"
    t.index ["user_id"], name: "index_carts_on_user_id_active", unique: true, where: "((status)::text = 'active'::text)"
  end

  create_table "cash_handovers", force: :cascade do |t|
    t.bigint "amount_handed_over"
    t.datetime "created_at", null: false
    t.string "handover_type", default: "transfer"
    t.text "note"
    t.bigint "receiver_id"
    t.bigint "sender_debt_snapshot"
    t.bigint "sender_id"
    t.string "status"
    t.bigint "tenant_id"
    t.datetime "updated_at", null: false
    t.datetime "verified_at"
    t.index ["receiver_id"], name: "index_cash_handovers_on_receiver_id"
    t.index ["sender_id", "created_at"], name: "index_cash_handovers_on_sender_id_and_created_at"
    t.index ["sender_id"], name: "index_cash_handovers_on_sender_id"
    t.index ["tenant_id"], name: "index_cash_handovers_on_tenant_id"
  end

  create_table "default_outlet_product_prices", force: :cascade do |t|
    t.integer "base_price", null: false
    t.datetime "created_at", null: false
    t.integer "floor_price", null: false
    t.bigint "product_id", null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_default_outlet_product_prices_on_product_id"
    t.index ["tenant_id", "product_id"], name: "idx_on_tenant_id_product_id_f23216a0a5", unique: true
    t.index ["tenant_id"], name: "index_default_outlet_product_prices_on_tenant_id"
  end

  create_table "guest_buyers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.text "notes"
    t.string "phone_number", null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "phone_number"], name: "index_guest_buyers_on_tenant_id_and_phone_number"
    t.index ["tenant_id"], name: "index_guest_buyers_on_tenant_id"
  end

  create_table "invoice_line_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "description"
    t.bigint "invoice_id", null: false
    t.bigint "item_id"
    t.string "item_type"
    t.bigint "product_id"
    t.integer "quantity"
    t.decimal "subtotal"
    t.decimal "unit_price"
    t.datetime "updated_at", null: false
    t.index ["invoice_id"], name: "index_invoice_line_items_on_invoice_id"
    t.index ["item_id"], name: "index_invoice_line_items_on_item_id"
    t.index ["product_id"], name: "index_invoice_line_items_on_product_id"
  end

  create_table "invoices", force: :cascade do |t|
    t.decimal "amount_due"
    t.decimal "amount_paid"
    t.bigint "billed_to_id", null: false
    t.string "billed_to_type", null: false
    t.datetime "created_at", null: false
    t.string "customer_name"
    t.string "invoice_number"
    t.bigint "invoiceable_id", null: false
    t.string "invoiceable_type", null: false
    t.date "issue_date"
    t.bigint "paid_to_id", null: false
    t.string "paid_to_type", null: false
    t.date "payment_due_date"
    t.string "status"
    t.bigint "tenant_id", null: false
    t.decimal "total_amount", precision: 15, scale: 2
    t.datetime "updated_at", null: false
    t.index ["billed_to_type", "billed_to_id"], name: "index_invoices_on_billed_to"
    t.index ["invoice_number"], name: "index_invoices_on_invoice_number"
    t.index ["invoiceable_type", "invoiceable_id"], name: "index_invoices_on_invoiceable"
    t.index ["paid_to_type", "paid_to_id"], name: "index_invoices_on_paid_to"
    t.index ["tenant_id"], name: "index_invoices_on_tenant_id"
  end

  create_table "material_ingredients", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_active", default: true
    t.bigint "material_id", null: false
    t.decimal "quantity", null: false
    t.bigint "raw_material_id", null: false
    t.string "unit"
    t.datetime "updated_at", null: false
    t.index ["material_id"], name: "index_material_ingredients_on_material_id"
    t.index ["raw_material_id"], name: "index_material_ingredients_on_raw_material_id"
  end

  create_table "material_stock_summaries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "last_calculated_at"
    t.datetime "last_movement_at"
    t.bigint "material_id", null: false
    t.bigint "stock_point_id"
    t.bigint "tenant_id", null: false
    t.decimal "total_quantity", precision: 15, scale: 2, default: "0.0", null: false
    t.decimal "total_value", precision: 15, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.index ["material_id", "tenant_id", "stock_point_id"], name: "idx_material_summaries_location", where: "(stock_point_id IS NOT NULL)"
    t.index ["material_id", "tenant_id", "stock_point_id"], name: "idx_material_summaries_unique_location", unique: true
    t.index ["material_id", "tenant_id"], name: "idx_material_summaries_tenant", where: "(stock_point_id IS NULL)"
    t.index ["material_id"], name: "index_material_stock_summaries_on_material_id"
    t.index ["stock_point_id"], name: "index_material_stock_summaries_on_stock_point_id"
    t.index ["tenant_id"], name: "index_material_stock_summaries_on_tenant_id"
  end

  create_table "materials", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "is_active", default: true, null: false
    t.string "name", null: false
    t.integer "purchase_price"
    t.string "sku", null: false
    t.string "unit", default: "Pcs", null: false
    t.datetime "updated_at", null: false
  end

  create_table "menu_permissions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "menu_key", null: false
    t.integer "parent_id"
    t.string "parent_menu_key"
    t.string "role", null: false
    t.string "tenant_level"
    t.datetime "updated_at", null: false
    t.string "user_type", null: false
    t.boolean "visible", default: true, null: false
    t.index ["parent_id"], name: "index_menu_permissions_on_parent_id"
    t.index ["parent_menu_key"], name: "index_menu_permissions_on_parent_menu_key"
    t.index ["user_type", "role", "tenant_level", "menu_key"], name: "index_menu_permissions_on_composite_key", unique: true
  end

  create_table "notifications", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "message", null: false
    t.bigint "notifiable_id"
    t.string "notifiable_type"
    t.datetime "read_at"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["created_at"], name: "index_notifications_on_created_at"
    t.index ["notifiable_type", "notifiable_id"], name: "index_notifications_on_notifiable_type_and_notifiable_id"
    t.index ["user_id", "read_at"], name: "index_notifications_on_user_id_and_read_at"
  end

  create_table "order_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "initial_stock", default: 0
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.jsonb "metadata"
    t.bigint "order_id", null: false
    t.decimal "quantity", precision: 15, scale: 2, default: "0.0"
    t.decimal "realization_qty", precision: 15, scale: 2, default: "0.0", comment: "Actual quantity produced"
    t.decimal "reject_qty", precision: 15, scale: 2, default: "0.0", comment: "Quantity rejected in QC"
    t.decimal "total_price", precision: 15, scale: 2, default: "0.0"
    t.string "type"
    t.decimal "unit_price", precision: 15, scale: 2, default: "0.0"
    t.datetime "updated_at", null: false
    t.index ["item_type", "item_id"], name: "index_purchase_order_items_on_item"
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["type"], name: "index_order_items_on_type"
  end

  create_table "orders", force: :cascade do |t|
    t.string "batch", comment: "Batch identifier for production orders"
    t.string "buyer_mode", default: "tenant", null: false
    t.boolean "child_approved"
    t.datetime "closed_at"
    t.integer "closed_by"
    t.datetime "created_at", null: false
    t.datetime "delivered_at"
    t.integer "delivered_by"
    t.decimal "delivery_cost", precision: 15, scale: 2, default: "0.0"
    t.string "delivery_method"
    t.bigint "destination_stock_point_id"
    t.datetime "finished_at", comment: "Production finish time"
    t.bigint "guest_buyer_id"
    t.jsonb "metadata", default: {}, null: false
    t.text "notes"
    t.bigint "outlet_id"
    t.boolean "parent_approved"
    t.string "payment_method"
    t.datetime "pick_time"
    t.bigint "sales_user_id"
    t.bigint "source_stock_point_id"
    t.datetime "start_at", comment: "Production start time"
    t.string "status"
    t.bigint "stock_point_id"
    t.bigint "tenant_id", null: false
    t.decimal "total_amount", precision: 15, scale: 2, default: "0.0"
    t.string "type"
    t.datetime "updated_at", null: false
    t.bigint "vendor_id"
    t.string "vendor_type"
    t.index ["buyer_mode"], name: "index_orders_on_buyer_mode"
    t.index ["closed_by"], name: "index_orders_on_closed_by"
    t.index ["delivered_by"], name: "index_orders_on_delivered_by"
    t.index ["delivery_method"], name: "index_orders_on_delivery_method"
    t.index ["destination_stock_point_id"], name: "index_orders_on_destination_stock_point_id"
    t.index ["guest_buyer_id"], name: "index_orders_on_guest_buyer_id"
    t.index ["metadata"], name: "index_orders_on_metadata", using: :gin
    t.index ["outlet_id"], name: "index_orders_on_outlet_id"
    t.index ["payment_method"], name: "index_orders_on_payment_method"
    t.index ["pick_time"], name: "index_orders_on_pick_time"
    t.index ["sales_user_id"], name: "index_orders_on_sales_user_id"
    t.index ["source_stock_point_id"], name: "index_orders_on_source_stock_point_id"
    t.index ["status"], name: "index_orders_on_status"
    t.index ["stock_point_id"], name: "index_orders_on_stock_point_id"
    t.index ["tenant_id"], name: "index_orders_on_tenant_id"
    t.index ["type"], name: "index_orders_on_type"
    t.index ["vendor_type", "vendor_id"], name: "index_purchase_orders_on_vendor"
  end

  create_table "outlet_order_plans", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "outlet_id", null: false
    t.integer "planned_qty", default: 0, null: false
    t.bigint "product_id", null: false
    t.datetime "updated_at", null: false
    t.index ["outlet_id"], name: "index_outlet_order_plans_on_outlet_id"
    t.index ["product_id"], name: "index_outlet_order_plans_on_product_id"
  end

  create_table "outlets", force: :cascade do |t|
    t.text "address"
    t.integer "approved_by_id"
    t.bigint "area_id", null: false
    t.integer "consecutive_e_grade_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.integer "credit_limit", default: 0
    t.integer "credit_score"
    t.string "district"
    t.text "full_address"
    t.string "health_grade", limit: 1
    t.integer "health_score"
    t.boolean "is_active", default: true
    t.datetime "last_health_calculated_at"
    t.float "lat", null: false
    t.boolean "location_locked", default: false, null: false
    t.float "long", null: false
    t.string "name", null: false
    t.integer "order_day"
    t.string "order_period"
    t.string "owner_name"
    t.string "phone_number"
    t.string "postal_code"
    t.string "province"
    t.string "qr_code_token"
    t.string "regency_city"
    t.datetime "rejected_at"
    t.text "rejection_reason"
    t.bigint "remaining_debt", default: 0
    t.decimal "sell_through_rate", precision: 5, scale: 4, default: "0.0", null: false
    t.string "status", default: "Draft"
    t.bigint "tenant_id", null: false
    t.bigint "tenant_user_id"
    t.integer "total_order_plan_qty", default: 0, null: false
    t.boolean "troublesome", default: false, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.string "village"
    t.decimal "waste_ratio", precision: 5, scale: 4, default: "0.0", null: false
    t.index ["approved_by_id"], name: "index_outlets_on_approved_by_id"
    t.index ["area_id"], name: "index_outlets_on_area_id"
    t.index ["credit_score"], name: "index_outlets_on_credit_score"
    t.index ["health_grade"], name: "index_outlets_on_health_grade"
    t.index ["health_score"], name: "index_outlets_on_health_score"
    t.index ["qr_code_token"], name: "index_outlets_on_qr_code_token", unique: true
    t.index ["tenant_id"], name: "index_outlets_on_tenant_id"
    t.index ["tenant_user_id"], name: "index_outlets_on_tenant_user_id"
    t.index ["troublesome"], name: "index_outlets_on_troublesome"
    t.index ["user_id"], name: "index_outlets_on_user_id"
  end

  create_table "packagings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_active"
    t.string "name"
    t.integer "outlet_base_price"
    t.integer "outlet_floor_price"
    t.integer "tenant_base_price"
    t.integer "tenant_floor_price"
    t.datetime "updated_at", null: false
  end

  create_table "payment_allocations", force: :cascade do |t|
    t.bigint "amount"
    t.datetime "created_at", null: false
    t.bigint "invoice_id", null: false
    t.bigint "payment_id", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_id"], name: "index_payment_allocations_on_invoice_id"
    t.index ["payment_id"], name: "index_payment_allocations_on_payment_id"
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "amount"
    t.string "code"
    t.bigint "collected_by_id"
    t.datetime "created_at", null: false
    t.text "note"
    t.bigint "paid_via_id"
    t.string "paid_via_type"
    t.bigint "payee_id"
    t.string "payee_type"
    t.bigint "payer_id"
    t.string "payer_type"
    t.string "payment_method"
    t.string "status"
    t.datetime "updated_at", null: false
  end

  create_table "plutus_accounts", force: :cascade do |t|
    t.string "account_type", null: false
    t.boolean "contra", default: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_type"], name: "index_plutus_accounts_on_account_type"
    t.index ["tenant_id", "account_type"], name: "index_plutus_accounts_on_tenant_id_and_account_type"
    t.index ["tenant_id", "name"], name: "index_plutus_accounts_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_plutus_accounts_on_tenant_id"
  end

  create_table "plutus_entries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "date", null: false
    t.string "description"
    t.string "reference"
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_plutus_entries_on_date"
    t.index ["reference"], name: "index_plutus_entries_on_reference"
    t.index ["tenant_id", "date"], name: "index_plutus_entries_on_tenant_id_and_date"
    t.index ["tenant_id"], name: "index_plutus_entries_on_tenant_id"
  end

  create_table "plutus_entry_details", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.decimal "credit", precision: 15, scale: 2, default: "0.0"
    t.decimal "debit", precision: 15, scale: 2, default: "0.0"
    t.string "description"
    t.bigint "entry_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "entry_id"], name: "index_plutus_entry_details_on_account_id_and_entry_id"
    t.index ["account_id"], name: "index_plutus_entry_details_on_account_id"
    t.index ["entry_id"], name: "index_plutus_entry_details_on_entry_id"
  end

  create_table "product_materials", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "material_id", null: false
    t.bigint "product_id", null: false
    t.float "quantity", default: 0.0, null: false
    t.datetime "updated_at", null: false
    t.index ["material_id"], name: "index_product_materials_on_material_id"
    t.index ["product_id"], name: "index_product_materials_on_product_id"
  end

  create_table "product_outlet_prices", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "outlet_id", null: false
    t.integer "price", null: false
    t.bigint "product_id", null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["outlet_id", "product_id"], name: "index_product_outlet_prices_on_outlet_id_and_product_id", unique: true
    t.index ["outlet_id"], name: "index_product_outlet_prices_on_outlet_id"
    t.index ["product_id"], name: "index_product_outlet_prices_on_product_id"
    t.index ["tenant_id", "product_id"], name: "index_product_outlet_prices_on_tenant_id_and_product_id"
    t.index ["tenant_id"], name: "index_product_outlet_prices_on_tenant_id"
  end

  create_table "product_stock_summaries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "last_calculated_at"
    t.datetime "last_movement_at"
    t.bigint "product_id", null: false
    t.bigint "stock_point_id"
    t.bigint "tenant_id", null: false
    t.decimal "total_quantity", precision: 15, scale: 2, default: "0.0", null: false
    t.decimal "total_value", precision: 15, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id", "tenant_id", "stock_point_id"], name: "idx_product_summaries_location", where: "(stock_point_id IS NOT NULL)"
    t.index ["product_id", "tenant_id", "stock_point_id"], name: "idx_product_summaries_unique_location", unique: true
    t.index ["product_id", "tenant_id"], name: "idx_product_summaries_tenant", where: "(stock_point_id IS NULL)"
    t.index ["product_id"], name: "index_product_stock_summaries_on_product_id"
    t.index ["stock_point_id"], name: "index_product_stock_summaries_on_stock_point_id"
    t.index ["tenant_id"], name: "index_product_stock_summaries_on_tenant_id"
  end

  create_table "product_tenants", force: :cascade do |t|
    t.bigint "product_id", null: false
    t.bigint "tenant_id", null: false
    t.index ["product_id"], name: "index_product_tenants_on_product_id"
    t.index ["tenant_id"], name: "index_product_tenants_on_tenant_id"
  end

  create_table "products", force: :cascade do |t|
    t.integer "base_price"
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "floor_price"
    t.boolean "is_active", default: true, null: false
    t.string "name", null: false
    t.integer "outlet_base_price"
    t.integer "outlet_floor_price"
    t.bigint "packaging_id"
    t.string "sku", null: false
    t.datetime "updated_at", null: false
    t.bigint "variant_id"
    t.index ["packaging_id"], name: "index_products_on_packaging_id"
    t.index ["variant_id"], name: "index_products_on_variant_id"
  end

  create_table "promotional_banners", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description", null: false
    t.date "end_date", null: false
    t.boolean "is_active", default: true, null: false
    t.string "name", null: false
    t.date "start_date", null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id"], name: "index_promotional_banners_on_tenant_id"
  end

  create_table "raw_material_stock_summaries", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "last_calculated_at"
    t.datetime "last_movement_at"
    t.bigint "raw_material_id", null: false
    t.bigint "stock_point_id"
    t.bigint "tenant_id", null: false
    t.decimal "total_quantity", precision: 15, scale: 2, default: "0.0", null: false
    t.decimal "total_value", precision: 15, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.index ["raw_material_id", "tenant_id", "stock_point_id"], name: "idx_raw_material_summaries_location", where: "(stock_point_id IS NOT NULL)"
    t.index ["raw_material_id", "tenant_id", "stock_point_id"], name: "idx_raw_material_summaries_unique_location", unique: true
    t.index ["raw_material_id", "tenant_id"], name: "idx_raw_material_summaries_tenant", where: "(stock_point_id IS NULL)"
    t.index ["raw_material_id"], name: "index_raw_material_stock_summaries_on_raw_material_id"
    t.index ["stock_point_id"], name: "index_raw_material_stock_summaries_on_stock_point_id"
    t.index ["tenant_id"], name: "index_raw_material_stock_summaries_on_tenant_id"
  end

  create_table "raw_materials", force: :cascade do |t|
    t.string "buyer_unit"
    t.string "code", null: false
    t.float "convertion_ratio"
    t.datetime "created_at", null: false
    t.boolean "is_active", default: true
    t.string "name", null: false
    t.string "stock_unit"
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_raw_materials_on_code", unique: true
  end

  create_table "reseller_product_prices", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_active", default: false, null: false
    t.integer "price", null: false
    t.bigint "product_id", null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_reseller_product_prices_on_product_id"
    t.index ["tenant_id", "product_id"], name: "index_reseller_product_prices_on_tenant_id_and_product_id", unique: true
    t.index ["tenant_id"], name: "index_reseller_product_prices_on_tenant_id"
  end

  create_table "roles", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.bigint "resource_id"
    t.string "resource_type"
    t.datetime "updated_at", null: false
    t.index ["name", "resource_type", "resource_id"], name: "index_roles_on_name_and_resource_type_and_resource_id"
    t.index ["resource_type", "resource_id"], name: "index_roles_on_resource"
  end

  create_table "sales_maintain_areas", force: :cascade do |t|
    t.bigint "area_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["area_id"], name: "index_sales_maintain_areas_on_area_id"
    t.index ["user_id", "area_id"], name: "index_sales_maintain_areas_on_user_id_and_area_id", unique: true
    t.index ["user_id"], name: "index_sales_maintain_areas_on_user_id"
  end

  create_table "solid_cable_messages", force: :cascade do |t|
    t.binary "channel", null: false
    t.bigint "channel_hash", null: false
    t.datetime "created_at", null: false
    t.binary "payload", null: false
    t.index ["channel"], name: "index_solid_cable_messages_on_channel"
    t.index ["channel_hash"], name: "index_solid_cable_messages_on_channel_hash"
    t.index ["created_at"], name: "index_solid_cable_messages_on_created_at"
  end

  create_table "stock_ledgers", force: :cascade do |t|
    t.decimal "balance_after", precision: 15, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.decimal "delta", precision: 15, scale: 2, null: false
    t.bigint "item_id"
    t.string "item_type"
    t.bigint "location_id"
    t.string "location_type"
    t.string "reason"
    t.bigint "reference_id"
    t.string "reference_type"
    t.bigint "stock_id", null: false
    t.integer "stock_type", default: 0, null: false
    t.bigint "tenant_id", null: false
    t.decimal "total_value", precision: 15, scale: 2, default: "0.0"
    t.decimal "unit_value", precision: 15, scale: 2, default: "0.0"
    t.datetime "updated_at", null: false
    t.index ["item_type", "item_id", "created_at"], name: "idx_stock_ledgers_item_date"
    t.index ["location_type", "location_id", "created_at"], name: "idx_stock_ledgers_location_date"
    t.index ["reference_type", "reference_id"], name: "index_stock_ledgers_on_reference"
    t.index ["reference_type", "reference_id"], name: "index_stock_ledgers_on_reference_type_and_reference_id"
    t.index ["stock_id", "created_at"], name: "index_stock_ledgers_on_stock_id_and_created_at"
    t.index ["stock_id"], name: "index_stock_ledgers_on_stock_id"
    t.index ["tenant_id", "created_at"], name: "index_stock_ledgers_on_tenant_id_and_created_at"
    t.index ["tenant_id"], name: "index_stock_ledgers_on_tenant_id"
  end

  create_table "stock_points", force: :cascade do |t|
    t.text "address"
    t.bigint "area_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "is_active", default: true, null: false
    t.boolean "is_default", default: false, null: false
    t.float "lat", null: false
    t.boolean "location_locked", default: false, null: false
    t.float "long", null: false
    t.string "name", null: false
    t.string "phone_number"
    t.string "qr_code_token"
    t.integer "stock_type", default: 0
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["area_id"], name: "index_stock_points_on_area_id"
    t.index ["qr_code_token"], name: "index_stock_points_on_qr_code_token", unique: true
    t.index ["tenant_id"], name: "index_stock_points_on_tenant_id"
  end

  create_table "stock_thresholds", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.decimal "min_quantity", precision: 15, scale: 2, default: "0.0", null: false
    t.decimal "reorder_quantity", precision: 15, scale: 2
    t.bigint "stock_point_id"
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["item_type", "item_id"], name: "index_stock_thresholds_on_item"
    t.index ["stock_point_id"], name: "index_stock_thresholds_on_stock_point_id"
    t.index ["tenant_id", "item_type", "item_id", "stock_point_id"], name: "idx_stock_thresholds_unique", unique: true
    t.index ["tenant_id"], name: "index_stock_thresholds_on_tenant_id"
  end

  create_table "stocks", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.decimal "initial_quantity", precision: 15, scale: 2, default: "0.0"
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.bigint "location_id"
    t.string "location_type"
    t.integer "lock_version", default: 0, null: false
    t.decimal "quantity", precision: 15, scale: 2, default: "0.0"
    t.integer "stock_type", default: 0, null: false
    t.bigint "tenant_id", null: false
    t.string "type"
    t.datetime "updated_at", null: false
    t.decimal "value", precision: 15, scale: 2, default: "0.0"
    t.index ["item_type", "item_id", "location_type", "location_id", "stock_type", "tenant_id"], name: "index_stocks_unique_item_location_type_tenant", unique: true
    t.index ["item_type", "item_id", "location_type", "location_id", "stock_type"], name: "idx_stocks_location_item_type"
    t.index ["item_type", "item_id"], name: "index_stocks_on_item"
    t.index ["location_type", "location_id", "item_type", "item_id"], name: "index_stocks_on_location_and_item"
    t.index ["location_type", "location_id"], name: "index_stocks_on_location_type_and_location_id"
    t.index ["stock_type"], name: "index_stocks_on_stock_type"
    t.index ["tenant_id"], name: "index_stocks_on_tenant_id"
    t.index ["type"], name: "index_stocks_on_type"
  end

  create_table "summary_reports", force: :cascade do |t|
    t.bigint "area_id"
    t.datetime "created_at", null: false
    t.string "dashboard_type"
    t.jsonb "metadata"
    t.bigint "outlet_id"
    t.bigint "sales_acquisition_id"
    t.bigint "sales_delivery_id"
    t.bigint "sales_maintain_id"
    t.bigint "stock_point_id"
    t.bigint "tenant_id"
    t.datetime "updated_at", null: false
    t.index ["area_id"], name: "index_summary_reports_on_area_id"
    t.index ["dashboard_type"], name: "index_summary_reports_on_dashboard_type"
    t.index ["outlet_id"], name: "index_summary_reports_on_outlet_id"
    t.index ["sales_acquisition_id"], name: "index_summary_reports_on_sales_acquisition_id"
    t.index ["sales_delivery_id"], name: "index_summary_reports_on_sales_delivery_id"
    t.index ["sales_maintain_id"], name: "index_summary_reports_on_sales_maintain_id"
    t.index ["stock_point_id"], name: "index_summary_reports_on_stock_point_id"
    t.index ["tenant_id"], name: "index_summary_reports_on_tenant_id"
  end

  create_table "supplier_raw_materials", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "default_price", default: 0, null: false
    t.boolean "is_active", default: true, null: false
    t.bigint "raw_material_id", null: false
    t.bigint "supplier_id", null: false
    t.datetime "updated_at", null: false
    t.index ["is_active"], name: "index_supplier_raw_materials_on_is_active"
    t.index ["raw_material_id"], name: "index_supplier_raw_materials_on_raw_material_id"
    t.index ["supplier_id", "raw_material_id"], name: "idx_on_supplier_id_raw_material_id_8d70f3727f", unique: true
    t.index ["supplier_id"], name: "index_supplier_raw_materials_on_supplier_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.string "address"
    t.datetime "created_at", null: false
    t.integer "default_term_of_payment", default: 0, null: false
    t.boolean "is_active", default: true, null: false
    t.string "name", null: false
    t.string "phone_number"
    t.datetime "updated_at", null: false
    t.index ["is_active"], name: "index_suppliers_on_is_active"
    t.index ["name"], name: "index_suppliers_on_name", unique: true
  end

  create_table "tenant_product_prices", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_active", default: false, null: false
    t.integer "price", null: false
    t.bigint "product_id", null: false
    t.bigint "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_tenant_product_prices_on_product_id"
    t.index ["tenant_id", "product_id"], name: "index_tenant_product_prices_on_tenant_id_and_product_id", unique: true
    t.index ["tenant_id"], name: "index_tenant_product_prices_on_tenant_id"
  end

  create_table "tenants", force: :cascade do |t|
    t.boolean "accounting_enabled", default: false, null: false
    t.string "address"
    t.datetime "created_at", null: false
    t.boolean "is_active", default: false
    t.boolean "is_had_production_plant", default: false, null: false
    t.string "level", default: "License", null: false
    t.string "name"
    t.string "owner_email"
    t.string "owner_name"
    t.string "owner_phone_number"
    t.bigint "parent_tenant_id"
    t.string "status", default: "new"
    t.datetime "updated_at", null: false
    t.index ["accounting_enabled"], name: "index_tenants_on_accounting_enabled"
    t.index ["is_active"], name: "index_tenants_on_is_active"
    t.index ["parent_tenant_id"], name: "index_tenants_on_parent_tenant_id"
    t.index ["status"], name: "index_tenants_on_status"
  end

  create_table "users", force: :cascade do |t|
    t.string "address", null: false
    t.bigint "area_id"
    t.datetime "created_at", null: false
    t.bigint "debt_balance", default: 0, null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "jti"
    t.string "name", null: false
    t.string "phone_number", null: false
    t.string "refresh_token"
    t.datetime "refresh_token_expires_at"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.bigint "tenant_id"
    t.string "type"
    t.datetime "updated_at", null: false
    t.string "username", null: false
    t.index ["area_id"], name: "index_users_on_area_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["jti"], name: "index_users_on_jti", unique: true, where: "(jti IS NOT NULL)"
    t.index ["phone_number"], name: "index_users_on_phone_number", unique: true
    t.index ["refresh_token"], name: "index_users_on_refresh_token", unique: true, where: "(refresh_token IS NOT NULL)"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["tenant_id"], name: "index_users_on_tenant_id"
    t.index ["type"], name: "index_users_on_type"
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  create_table "users_roles", id: false, force: :cascade do |t|
    t.bigint "role_id"
    t.bigint "user_id"
    t.index ["role_id"], name: "index_users_roles_on_role_id"
    t.index ["user_id", "role_id"], name: "index_users_roles_on_user_id_and_role_id"
    t.index ["user_id"], name: "index_users_roles_on_user_id"
  end

  create_table "variants", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_active", default: false
    t.string "name"
    t.datetime "updated_at", null: false
    t.index ["is_active"], name: "index_variants_on_is_active"
  end

  create_table "versions", force: :cascade do |t|
    t.datetime "created_at"
    t.string "event", null: false
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.text "object"
    t.string "whodunnit"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "areas", "tenants"
  add_foreign_key "assignments", "outlets"
  add_foreign_key "cart_items", "carts"
  add_foreign_key "cart_items", "products"
  add_foreign_key "default_outlet_product_prices", "products"
  add_foreign_key "invoice_line_items", "invoices"
  add_foreign_key "invoice_line_items", "products"
  add_foreign_key "material_ingredients", "materials"
  add_foreign_key "material_ingredients", "raw_materials"
  add_foreign_key "material_stock_summaries", "materials"
  add_foreign_key "material_stock_summaries", "stock_points"
  add_foreign_key "notifications", "users"
  add_foreign_key "order_items", "orders"
  add_foreign_key "orders", "guest_buyers"
  add_foreign_key "orders", "outlets"
  add_foreign_key "orders", "stock_points"
  add_foreign_key "orders", "stock_points", column: "destination_stock_point_id"
  add_foreign_key "orders", "stock_points", column: "source_stock_point_id"
  add_foreign_key "outlet_order_plans", "outlets"
  add_foreign_key "outlet_order_plans", "products"
  add_foreign_key "payment_allocations", "invoices"
  add_foreign_key "payment_allocations", "payments"
  add_foreign_key "plutus_entry_details", "plutus_accounts", column: "account_id"
  add_foreign_key "plutus_entry_details", "plutus_entries", column: "entry_id"
  add_foreign_key "product_materials", "materials"
  add_foreign_key "product_materials", "products"
  add_foreign_key "product_outlet_prices", "outlets"
  add_foreign_key "product_outlet_prices", "products"
  add_foreign_key "product_stock_summaries", "products"
  add_foreign_key "product_stock_summaries", "stock_points"
  add_foreign_key "product_tenants", "products"
  add_foreign_key "products", "packagings"
  add_foreign_key "raw_material_stock_summaries", "raw_materials"
  add_foreign_key "raw_material_stock_summaries", "stock_points"
  add_foreign_key "reseller_product_prices", "products"
  add_foreign_key "sales_maintain_areas", "areas"
  add_foreign_key "sales_maintain_areas", "users"
  add_foreign_key "stock_ledgers", "stocks"
  add_foreign_key "stock_thresholds", "stock_points"
  add_foreign_key "summary_reports", "outlets"
  add_foreign_key "summary_reports", "stock_points"
  add_foreign_key "supplier_raw_materials", "raw_materials"
  add_foreign_key "supplier_raw_materials", "suppliers"
  add_foreign_key "tenant_product_prices", "products"
  add_foreign_key "users", "areas"
end
