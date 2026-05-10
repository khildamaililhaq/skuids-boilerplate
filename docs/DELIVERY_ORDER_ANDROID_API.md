# Delivery Order API - Android Implementation Guide

## Base URL
```
/api/v1/outlets/{outlet_id}/delivery_orders
```

---

## Authentication
All endpoints require Bearer token authentication:
```
Authorization: Bearer {token}
```

---

## Workflow Overview

```
PRE-PUBLISH (Draft Status):
┌─────────────┐   ┌─────────────┐   ┌─────────────┐   ┌─────────────┐   ┌─────────────┐
│ 1. Create   │ → │ 2. Drop     │ → │ 3. Bonus    │ → │ 4. Promo/   │ → │ 5. Publish  │
│    (Draft)  │   │    Items    │   │    Items    │   │    Sample   │   │             │
└─────────────┘   └─────────────┘   └─────────────┘   └─────────────┘   └─────────────┘
                                                                               ↓
POST-PUBLISH (Published Status):
┌─────────────┐   ┌─────────────┐   ┌─────────────┐   ┌─────────────┐
│ 6. Leftover │ → │ 7. Waste    │ → │ 8. Moved    │ → │ 9. Close &  │
│    Items    │   │    Items    │   │    Items    │   │    Invoice  │
└─────────────┘   └─────────────┘   └─────────────┘   └─────────────┘
```

**Status Flow:** `draft` → `published` → `closed`

---

## Data Models

### DeliveryOrder
```kotlin
data class DeliveryOrder(
    val id: Int,
    val outletId: Int,
    val tenantId: Int,
    val status: String, // "draft", "published", "closed"
    val totalAmount: String,
    val deliveredAt: String?,
    val closedAt: String?,
    val createdAt: String,
    val updatedAt: String,
    val dropItems: List<OrderItem>,
    val bonusItems: List<OrderItem>,
    val promoItems: List<OrderItem>,
    val sampleItems: List<OrderItem>,
    val leftoverItems: List<OrderItem>,
    val spoiledItems: List<OrderItem>,
    val expiredItems: List<OrderItem>,
    val leakedItems: List<OrderItem>,
    val movedItems: List<OrderItem>,
    val soldItems: List<OrderItem>
)
```

### OrderItem
```kotlin
data class OrderItem(
    val id: Int,
    val itemId: Int,
    val itemType: String, // "Product"
    val quantity: Int,
    val unitPrice: Double,
    val totalPrice: Double,
    val item: Product?,
    val itemName: String?
)
```

### Invoice
```kotlin
data class Invoice(
    val id: Int,
    val invoiceNumber: String, // Format: INV/YYYY/MM/XXXX
    val issueDate: String,
    val paymentDueDate: String,
    val status: String, // "unpaid", "paid"
    val totalAmount: String,
    val amountPaid: String,
    val amountDue: String,
    val lineItems: List<InvoiceLineItem>
)
```

---

## API Endpoints

### 1. Create Delivery Order
```http
POST /api/v1/outlets/{outlet_id}/delivery_orders
```

**Body:**
```json
{
  "delivery_order": {
    "outlet_id": 10,
    "tenant_id": 1
  }
}
```

**Response (201):** Returns DeliveryOrder with status "draft"

---

### 2. Add Drop Items (Commercial Items)
```http
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/drop_items
```

**Body:**
```json
{
  "delivery_order": {
    "drop_items_attributes": [
      { "item_id": 1, "item_type": "Product", "quantity": 20, "unit_price": 5000 },
      { "item_id": 2, "item_type": "Product", "quantity": 10, "unit_price": 10000 }
    ]
  }
}
```

---

### 3. Add Bonus Items (Free)
```http
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/bonus_items
```

**Body:**
```json
{
  "delivery_order": {
    "bonus_items_attributes": [
      { "item_id": 1, "item_type": "Product", "quantity": 5 }
    ]
  }
}
```

---

### 4. Add Promo & Sample Items
```http
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/promo_items
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/sample_items
```

Same format as bonus_items.

---

### 5. Publish Order
```http
POST /api/v1/outlets/{outlet_id}/delivery_orders/{id}/publish
```

**What happens:**
1. Locks prices from ProductOutletPrice
2. Validates stock availability from sales user
3. Transfers stock from Sales → Outlet
4. Changes status to `published`

**Response (200):** DeliveryOrder with locked prices

**Error (422):**
```json
{
  "errors": ["Stok tidak mencukupi untuk Green Tea. Tersedia: 10, Dibutuhkan: 20"]
}
```

---

### 6. Add Leftover Items (After Selling)
```http
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/leftover_items
```

**Body:**
```json
{
  "delivery_order": {
    "leftover_items_attributes": [
      { "item_id": 1, "item_type": "Product", "quantity": 5 },
      { "item_id": 2, "item_type": "Product", "quantity": 3 }
    ]
  }
}
```

**Validation:** Leftover cannot exceed total delivered stock.

---

### 7. Add Waste Items (Spoiled/Expired/Leaked)
```http
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/spoiled_items
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/expired_items
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/leaked_items
```

Same format as leftover_items.

---

### 8. Add Moved Items (Return to Sales)
```http
PUT /api/v1/outlets/{outlet_id}/delivery_orders/{id}/moved_items
```

Same format as leftover_items. These items return to sales user.

---

### 9. Close Order & Generate Invoice (LAST)
```http
POST /api/v1/outlets/{outlet_id}/delivery_orders/{id}/close
```

**What happens:**
1. Calculates sold items (delivered - leftover - waste - moved)
2. Generates free stock (from bonus, promo, sample)
3. Transfers waste to StockPoint
4. Transfers moved items back to Sales
5. Generates Invoice
6. Changes status to `closed`

**Response (200):**
```json
{
  "delivery_order": {
    "id": 1,
    "status": "closed",
    "sold_items": [
      { "id": 100, "quantity": 15, "unit_price": 5000, "total_price": 75000 }
    ]
  },
  "invoice": {
    "id": 1,
    "invoice_number": "INV/2026/01/0001",
    "issue_date": "2026-01-24",
    "payment_due_date": "2026-01-31",
    "status": "unpaid",
    "total_amount": "150000.0",
    "amount_paid": "0.0",
    "amount_due": "150000.0",
    "line_items": [
      {
        "id": 1,
        "description": "Green Tea 500ml",
        "product_id": 1,
        "quantity": 15,
        "unit_price": "5000.0",
        "subtotal": "75000.0",
        "item_type": "sold"
      }
    ]
  }
}
```

---

## Quick Reference

| Stage | Endpoint | Method | Required |
|-------|----------|--------|----------|
| 1. Create | `/delivery_orders` | POST | ✅ |
| 2. Drop Items | `/delivery_orders/{id}/drop_items` | PUT | ✅ |
| 3. Bonus Items | `/delivery_orders/{id}/bonus_items` | PUT | Optional |
| 4. Promo Items | `/delivery_orders/{id}/promo_items` | PUT | Optional |
| 4. Sample Items | `/delivery_orders/{id}/sample_items` | PUT | Optional |
| 5. Publish | `/delivery_orders/{id}/publish` | POST | ✅ |
| 6. Leftover | `/delivery_orders/{id}/leftover_items` | PUT | ✅ |
| 7. Spoiled | `/delivery_orders/{id}/spoiled_items` | PUT | Optional |
| 7. Expired | `/delivery_orders/{id}/expired_items` | PUT | Optional |
| 7. Leaked | `/delivery_orders/{id}/leaked_items` | PUT | Optional |
| 8. Moved | `/delivery_orders/{id}/moved_items` | PUT | Optional |
| 9. Close | `/delivery_orders/{id}/close` | POST | ✅ |

---

## Error Handling

All errors return:
```json
{
  "errors": ["Error message 1", "Error message 2"]
}
```

| Code | Description |
|------|-------------|
| 200 | Success |
| 201 | Created |
| 401 | Unauthorized |
| 404 | Not Found |
| 422 | Validation Error |

---

*Last Updated: January 2026*
