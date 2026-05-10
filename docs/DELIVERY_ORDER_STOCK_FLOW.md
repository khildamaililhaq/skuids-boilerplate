# Delivery Order Stock Flow Documentation - MULTI STAGE

## ✅ Implementation Status

**Version:** 2.0 (Multi-Stage Form Architecture)  
**Status:** ✅ **FULLY IMPLEMENTED**  
**Last Updated:** December 2024

**Implementation completed:**
- ✅ LeftoverItem model with validations
- ✅ PublishService with ProductOutletPrice integration
- ✅ CloseService with LeftoverItem model and invoice generation
- ✅ InvoiceGenerateService
- ✅ Controller with all 12 stage endpoints
- ✅ Routes configuration
- ✅ InvoiceSerializer
- ✅ Comprehensive RSwag specs

**See:** [DELIVERY_ORDER_IMPLEMENTATION_COMPLETE.md](../DELIVERY_ORDER_IMPLEMENTATION_COMPLETE.md) for detailed implementation summary.

---

## Overview
Dokumentasi lengkap tentang alur stock pada Delivery Order menggunakan **Multi-Stage Form** dengan validasi di setiap tahap.

---

## Multi-Stage Form Architecture

### Stage Flow:
```
1. Create Order (Draft) → Endpoint: POST /delivery_orders
2. Drop Items → Endpoint: PUT /delivery_orders/:id/drop_items
3. Bonus Items → Endpoint: PUT /delivery_orders/:id/bonus_items
4. Promo Items → Endpoint: PUT /delivery_orders/:id/promo_items
5. Sample Items → Endpoint: PUT /delivery_orders/:id/sample_items
6. Publish → Endpoint: PUT /delivery_orders/:id/publish
7. Leftover Items → Endpoint: PUT /delivery_orders/:id/leftover_items
8. Spoiled Items → Endpoint: PUT /delivery_orders/:id/spoiled_items
9. Expired Items → Endpoint: PUT /delivery_orders/:id/expired_items
10. Leaked Items → Endpoint: PUT /delivery_orders/:id/leaked_items
11. Moved Items → Endpoint: PUT /delivery_orders/:id/moved_items
12. Close → Endpoint: PUT /delivery_orders/:id/close (Generate Invoice)
```

**Benefits:**
- ✅ Validasi di setiap tahap
- ✅ User bisa save progress
- ✅ Error handling lebih granular
- ✅ Bisa edit sebelum publish/close

---

## Business Flow

### 1. DROP/OPENING Process (Multi-Stage)
Proses pengantaran barang dari Sales (User) ke Outlet dengan validasi bertahap.

**Stage 1: Create Order**
```http
POST /api/v1/outlets/:outlet_id/delivery_orders
{
  "delivery_order": {
    "tenant_id": 1
  }
}
```
- Status: `draft`
- Validasi: outlet & tenant valid

**Stage 2-5: Input Items**
Sales input items satu per satu dengan validasi:

**Stage 2: Drop Items** (Komersil berbayar)
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/drop_items
{
  "delivery_order": {
    "drop_items_attributes": [
      { "product_id": 1, "qty": 10 }
    ]
  }
}
```
- Validasi: Product exists, stock sales cukup
- **Harga:** Ambil dari `ProductOutletPrice` untuk outlet ini
- Bisa edit sebelum publish

**Stage 3: Bonus Items** (Gratis)
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/bonus_items
```
- unit_price = 0 (gratis)
- Validasi: Stock sales cukup

**Stage 4: Promo Items** (Gratis)
**Stage 5: Sample Items** (Gratis)

**Stage 6: Publish**
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/publish
```
- Final validation semua items
- Lock harga dari `ProductOutletPrice` ke `drop_items.unit_price`
- Transfer stock: User → Outlet
- Status: `published`

**Stock Movement saat Publish:**
```
User (Sales) → Outlet
  - Drop Items (berbayar)
  - Bonus Items (gratis)
  - Promo Items (gratis)
  - Sample Items (gratis)
```

**Service:** `DeliveryOrders::PublishService`
**Stock Service Used:** `Stocks::TransferService`

---

### 2. CLOSE Process
Proses penutupan dan perhitungan penjualan.

**Steps:**
1. Sales input **leftover_items** (sisa total barang di outlet)
2. Sales input **spoiled_items** (barang basi dari leftover)
3. Sales input **expired_items** (barang kadaluarsa dari leftover)
4. Sales input **leaked_items** (barang bocor dari leftover)
5. Sales input **moved_items** (barang yang dipindah ke outle lain nantinya dari leftover)
6. Sales **close** delivery order

**Automatic Calculations:**
- System auto-calculate **sold_items** (barang terjual berbayar)
- System auto-generate **free stock records** (bonus/promo/sample)
- System calculate **stock akhir bersih** di outlet
- **System auto-generate Invoice** dengan detail:
  - Sold items (berbayar) dengan harga dari ProductOutletPrice
  - Free items (bonus/promo/sample) dengan nilai 0
  - Total amount, payment due

**Stock Movement saat Close:**
```
Outlet → StockPoint (waste items):
  - Spoiled Items
  - Expired Items
  - Leaked Items

Outlet → User (moved items):
  - Moved Items

Stock remains at Outlet:
  - Stock akhir bersih = leftover - (spoiled + expired + leaked + moved)
```

**Service:** `DeliveryOrders::CloseService`

---

## Formulas

### SOLD ITEMS (Berbayar)
```
sold = stok_awal + drop - leftover
```

**Explanation:**
- Hanya drop items (komersil) yang masuk perhitungan penjualan
- Bonus/Promo/Sample TIDAK masuk hitungan penjualan
- Dicatat terpisah dengan nilai 0 (free stock)
- **Harga:** Diambil dari `ProductOutletPrice` saat publish (locked)

### FREE STOCK (Gratis)
```
Bonus Items: qty dari bonus, unit_price = 0
Promo Items: qty dari promo, unit_price = 0
Sample Items: qty dari sample, unit_price = 0
```

**Explanation:**
- Tetap tercatat sebagai stock movement
- Nilai transaksi = 0 (gratis)
- Flag metadata: `{ type: 'bonus'/'promo'/'sample' }`

### STOCK AKHIR BERSIH
```
stock_akhir_bersih = leftover - (spoiled + expired + leaked + moved)
```

**Explanation:**
- Leftover = total sisa di outlet (termasuk semua items)
- Dikurangi waste items (spoiled, expired, leaked)
- Dikurangi moved items (yang dipindah)

---

## Contoh Kalkulasi

### Scenario:
Product: Green Tea 500ml
ProductOutletPrice untuk outlet ini: Rp 10.000

Stok awal di outlet: 3
Drop (komersil): 5 (harga Rp 10.000 dari ProductOutletPrice)
Bonus: 2 (gratis)
Promo: 1 (gratis)
Sample: 1 (gratis)

Total stok di outlet = 3 + 5 + 2 + 1 + 1 = 12

Multi-Stage Input:
Stage 7 - Leftover: 6 (tersisa di outlet)
Stage 8 - Spoiled: 1 (basi dari leftover)
Stage 9 - Expired: 1 (kadaluarsa dari leftover)
Stage 10 - Leaked: 1 (bocor dari leftover)
Stage 11 - Moved: 2 (dipindah dari leftover)
```

### Calculations at Close:

**1. Sold Items (Berbayar):**
```
sold = stok_awal + drop - leftover
sold = 3 + 5 - 6 = 2

SoldItem record:
- quantity: 2
- unit_price: Rp 10.000 (dari ProductOutletPrice, locked saat publish)
- total_price: Rp 20.000p_item]
- total_price: 2 × unit_price
```

**2. Free Stock Records:**
```
Bonus Items:
- quantity: 2
- unit_price: 0
- total_price: 0
- metadata: { type: 'bonus' }

Promo Items:
- quantity: 1
- unit_price: 0
- total_price: 0
- metadata: { type: 'promo' }

Sample Items:
- quantity: 1
- unit_price: 0
- total_price: 0
- metadata: { type: 'sample' }
```

**3. Stock Akhir Bersih:**
```
stock_akhir_bersih = leftover - (spoiled + expired + leaked + moved)
stock_akhir_bersih = 6 - (1 + 1 + 1 + 2) = 1

St4. Invoice Generation (Auto at Close):**
```
Invoice:
- delivery_order_id: 1
- invoice_number: INV/2026/01/0001
- issue_date: 2026-01-24
- due_date: 2026-01-31 (7 days from issue)
- status: unpaid

Line Items:
1. Green Tea 500ml (Sold)
   - qty: 2
   - unit_price: Rp 10.000
   - subtotal: Rp 20.000

Content-Type: application/json

Response:
{
  "id": 1,
  "status": "published",
  "published_at": "2026-01-24T10:00:00Z",
  "published_by_id": 5,
  "drop_items": [
    {
      "product_id": 1,
      "quantity": 10,
      "unit_price": 10000,  // Locked from ProductOutletPrice
      "total_price": 100000
    }
  ]
}
```

### Stage 7: Leftover Items (Required)
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/leftover_items
Content-Type: application/json

Request:
{
  "delivery_order": {
    "leftover_items_attributes": [
      { "product_id": 1, "qty": 30 },
      { "product_id": 2, "qty": 15 }
    ]
  }
}

Response:
{
  "id": 1,
  "status": "published",
  "leftover_items": [
    {
      "id": 10,
      "product_id": 1,
      "quantity": 30
    }
  ]
}

Validations:
- leftover <= (initial_stock + drop + bonus + promo + sample)
- Product must exist in delivery order
```

### Stage 8-11: Waste & Moved Items
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/spoiled_items
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/expired_items
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/leaked_items
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/moved_items

Validations:
- waste_qty <= leftover_qty for each product
- moved_qty <= leftover_qty for each product
```

### Stage 12: Close & Generate Invoice
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/close
Content-Type: application/json

Response:
{
  "id": 1,
  "status": "closed",
  "closed_at": "2026-01-24T15:00:00Z",
  "closed_by_id": 5,
  "sold_items": [
    {LeftoverItem, SoldItem, etc.)
- item_type (polymorphic: Product)
- item_id
- quantity
- unit_price (from ProductOutletPrice for drop_items, 0 for free items)
- total_price
- metadata (jsonb)
```

### Item Types:
1. **DropItem** - Barang komersil berbayar (harga dari ProductOutletPrice)
2. **BonusItem** - Barang bonus (gratis, value = 0)
3. **PromoItem** - Barang promo (gratis, value = 0)
4. **SampleItem** - Barang sampel (gratis, value = 0)
5. **LeftoverItem** - **NEW MODEL** - Sisa barang (untuk kalkulasi sold)
6. **SoldItem** - Auto-generated, record penjualan + free stock
7. **SpoiledItem** - Barang basi (waste)
8. **ExpiredItem** - Barang kadaluarsa (waste)
9. **LeakedItem** - Barang bocor (waste)
10. **MovedItem** - Barang dipindah ke sales lain

### ProductOutletPrice
```ruby
# Table: product_outlet_prices
- id
- outlet_id
- product_id
- price (harga khusus untuk outlet ini)
- created_at
- updated_at
```

**Usage:**
- Saat sales input `drop_items`, harga diambil dari `ProductOutletPrice`
- Harga di-lock saat publish ke `drop_items.unit_price`
- Jika tidak ada ProductOutletPrice, gunakan default product price
    "issue_date": "2026-01-24",
    "due_date": "2026-01-31",
    "total_amount": 120000,
    "amount_paid": 0,
    "amount_due": 120000,
    "status": "unpaid"
  }tent-Type: application/json

Req**Lock prices** from ProductOutletPrice to drop_items.unit_price
3. Check sales stock availability
4. Transfer drop_items (User → Outlet)
5. Transfer bonus_items (User → Outlet)
6. Transfer promo_items (User → Outlet)
7. Transfer sample_items (User → Outlet)
8. Update status to `published`

### 3. `DeliveryOrders::CloseService`
Handle CLOSE process, calculations, and invoice generation.

**Steps:**
1. Validate order is published
2. **Validate leftover_items exist** (required model)
3. Validate waste items <= leftover
4. **Calculate and generate sold_items** (berbayar)
5. **Generate free stock records** (bonus/promo/sample)
6. Transfer spoiled_items (Outlet → StockPoint)
7. Transfer expired_items (Outlet → StockPoint)
8. Transfer leaked_items (Outlet → StockPoint)
9. Transfer moved_items (Outlet → User)
10. **Generate Invoice** with all line items
11. Update status to `closed`

### 4. `Invoices::GenerateFromDeliveryOrderService` (NEW)
Generate invoice from closed delivery order.

**Steps:**
1. Create Invoice record
2. Generate invoice number (INV/YYYY/MM/XXXX)
3. Set issue_date = closed_at
4. Set due_date = issue_date + 7 days
5. Create line items from sold_items + free_items
6. Calculate total_amount (only from sold_items)
7. Set status = unpaid
      "unit_price": 10000,  // From ProductOutletPrice
      "total_price": 100000
    }
  ]
}
```

### Stage 3-5: Bonus/Promo/Sample Items
Similar format, unit_price = 0

### Stage 6:
## API Payload Format

### Publish Endpoint
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/publish

Response:
{
  "id": 1,
  "status": "published",
  "published_at": "2026-01-24T10:00:00Z",
  "published_by_id": 5
}
```

### Close Endpoint
```http
PUT /api/v1/outlets/:outlet_id/delivery_orders/:id/close

Request Body:
{
  "delivery_order": {
    "leftover_items_attributes": [
      { "product_id": 1, "qty": 30 },
      { "product_id": 2, "qty": 15 }
    ],
    "spoiled_items_attributes": [
      { "product_id": 1, "qty": 5 }
    ],
    "expired_items_attributes": [
      { "product_id": 1, "qty": 3 }
    ],
    "leaked_items_attributes": [
      { "product_id": 2, "qty": 2 }
    ],
    "moved_items_attributes": [
      { "product_id": 1, "qty": 10 }
    ]
  }
}

Response:
{
  "id": 1,
  "status": "closed",
  "closed_at": "2026-01-24T15:00:00Z",
  "closed_by_id": 5,
  "sold_items": [
    {
      "product_id": 1,
      "quantity": 12,
      "unit_price": 10000,
      "total_price": 120000
    }
  ],
  "free_items": [
    {
      "product_id": 1,
      "quantity": 5,
      "unit_price": 0,
      "total_price": 0,
      "metadata": { "type": "bonus" }
    }
  ]
}
```

---

## Database Schema

### OrderItems STI
All item types inherit from `OrderItem`:

```ruby
# Base table: order_items
- id
- order_id
- type (STI: DropItem, BonusItem, PromoItem, SampleItem, SoldItem, etc.)
- item_type (polymorphic: Product)
- item_id
- quantity
- unit_price
- total_price
- metadata (jsonb)
```

### Item Types:
1. **DropItem** - Barang komersil berbayar
2. **BonusItem** - Barang bonus (gratis, value = 0)
3. **PromoItem** - Barang promo (gratis, value = 0)
4. **SampleItem** - Barang sampel (gratis, value = 0)
5. **SoldItem** - Auto-generated, record penjualan + free stock
6. **SpoiledItem** - Barang basi (waste)
7. **Multi-stage:** Setiap stage punya endpoint dengan validasi
2. **LeftoverItem:** Gunakan model untuk validasi dan kalkulasi
3. **Harga:** Ambil dari ProductOutletPrice, lock saat publish
4. **Sold calculation:** Hanya untuk drop items (berbayar)
5. **Free items:** Dicatat terpisah dengan nilai 0
6. **Stock movements:** Selalu tercatat di StockMovement
7. **Invoice:** Auto-generate saat close

### ❌ DON'Ts:
1. Jangan skip validasi di setiap stage
2. Jangan hitung bonus/promo/sample dalam sold_items berbayar
3. Jangan lupa waste items harus dipindah ke StockPoint
4. Jangan gunakan harga default product (gunakan ProductOutletPrice)
5. Jangan close tanpa leftover_items (required
**Parameters:**
- `item` - Product/Material
- `quantity` - Qty to transfer
- `from_location` - Source (User, StockPoint, Outlet)
- `to_location` - Destination (User, StockPoint, Outlet)
- `tenant`
- `reason` - :transfer, :delivery, :adjustment
- `notes` - Description
- `unit_price` - For valuation

**Uses:** `Stocks::ProductStockOutService` (FIFO + expiration aware)

### 2. `DeliveryOrders::PublishService`
HanValidation Rules

### Drop Items Stage:
- [ ] Product exists
- [ ] Product has ProductOutletPrice for this outlet
- [ ] Sales stock >= qty
- [ ] Unit price locked from ProductOutletPrice

### Leftover Items Stage:
- [ ] Leftover qty <= (initial_stock + drop + bonus + promo + sample)
- [ ] Product must exist in delivery order items
- [ ] Required before close

### Waste Items Stage:
- [ ] Spoiled + Expired + Leaked + Moved <= Leftover
- [ ] Each waste item validated separately
- [ ] Product must exist in leftover_items

### Close Stage:
- [ ] Order must be published
- [ ] LeftoverItems must exist
- [ ] All validations passed
- [ ] Invoice generated successfully

---

## Testing Checklist

### Multi-Stage Flow:
- [ ] Each endpoint validates correctly
- [ ] Can edit items before publish
- [ ] Cannot edit after publish
- [ ] Progress saved at each stage

### Stock Flow:
- [ ] Publish transfers all items correctly
- [ ] Prices locked from ProductOutletPrice
- [ ] Sold calculation excludes free items
- [ ] Free stock records created with value 0
- [ ] Waste items transferred to StockPoint
- [ ] Moved items transferred to User
- [ ] Stock akhir bersih calculated correctly
- [ ] StockMovements created for all transfers

### Invoice:
- [ ] Invoice generated on close
- [ ] Invoice number unique and sequential
- [ ] Line items include sold + free items
- [ ] Total amount = only sold items
- [ ] Status = unpaid initially

### General:
- [ ] Error messages in Bahasa Indonesia
- [ ] FIFO + expiration logic applied
- [ ] Batch tracking maintained
- [ ] LeftoverItem model validations work

---

## Implementation Checklist

### Models:
- [ ] Create LeftoverItem model (inherit OrderItem)
- [ ] Add validations to LeftoverItem
- [ ] Update DeliveryOrder associations

### Services:
- [ ] Update PublishService (lock ProductOutletPrice)
- [ ] Update CloseService (use LeftoverItem model)
- [ ] Create GenerateInvoiceService

### Controllers:
- [ ] Add leftover_items endpoint
- [ ] Add validations per stage
- [ ] Update close to generate invoice

### Migrations:
- [ ] Ensure order_items.metadata is jsonb
- [ ] Ensure product_outlet_prices exists

---

**Last Updated:** January 24, 2026
**Version:** 2.0 (Multi-Stage + ProductOutletPrice + Invoice)over_items input
3. **Calculate and generate sold_items** (berbayar)
4. **Generate free stock records** (bonus/promo/sample)
5. Transfer spoiled_items (Outlet → StockPoint)
6. Transfer expired_items (Outlet → StockPoint)
7. Transfer leaked_items (Outlet → StockPoint)
8. Transfer moved_items (Outlet → User)
9. Update status to `closed`

---

## Stock Movement Tracking

All transfers create `StockMovement` records:

```ruby
ProductStockMovement:
- stock_id
- order_id (delivery_order)
- quantity_change (+ or -)
- reason (:delivery, :transfer, :adjustment)
- notes (description in Bahasa Indonesia)
- created_at
```

**Movement Types:**
1. **Publish:** User → Outlet (reason: :delivery)
2. **Close Waste:** Outlet → StockPoint (reason: :adjustment)
3. **Close Moved:** Outlet → User (reason: :transfer)

---

## Key Points

### ✅ DO's:
1. **Leftover** diinput FIRST (total sisa termasuk semua items)
2. **Sold calculation** hanya untuk drop items (berbayar)
3. **Free items** dicatat terpisah dengan nilai 0
4. **Stock movements** selalu tercatat di StockMovement
5. **Harga** locked saat order dibuka (dari drop_item.unit_price)

### ❌ DON'Ts:
1. Jangan hitung bonus/promo/sample dalam sold_items berbayar
2. Jangan skip free stock records (tetap harus dicatat)
3. Jangan lupa waste items harus dipindah ke StockPoint
4. Jangan gunakan harga saat close (gunakan harga saat publish)

---

## Error Handling

All services use Bahasa Indonesia for error messages:

```ruby
"Order harus dipublish terlebih dahulu sebelum ditutup"
"Item tersisa (leftover) harus diinput"
"Stok tidak mencukupi untuk [product]. Tersedia: X, Dibutuhkan: Y"
"Stock Point tidak ditemukan untuk area [area_name]"
```

---

## Testing Checklist

- [ ] Publish transfers all items correctly
- [ ] Sold calculation excludes free items
- [ ] Free stock records created with value 0
- [ ] Waste items transferred to StockPoint
- [ ] Moved items transferred to User
- [ ] Stock akhir bersih calculated correctly
- [ ] StockMovements created for all transfers
- [ ] Error messages in Bahasa Indonesia
- [ ] FIFO + expiration logic applied
- [ ] Batch tracking maintained

---

**Last Updated:** January 24, 2026
**Version:** 1.0
