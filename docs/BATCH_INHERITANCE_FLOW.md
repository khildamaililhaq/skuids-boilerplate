# Batch Inheritance Flow Diagram

## ProductPurchaseOrder Workflow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        PARENT TENANT (HJ Owned)                         │
│  Stock Point: Main Warehouse                                            │
│                                                                          │
│  Product A Stock:                                                       │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 60   │ Batch: B001│ Expiry: 2026-│ Value: │               │
│  │                │            │ 12-31        │ 1000   │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 40   │ Batch: B002│ Expiry: 2027-│ Value: │               │
│  │                │            │ 01-15        │ 1000   │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
└─────────────────────────────────────────────────────────────────────────┘
                              │
                              │ mark_pack (DEDUCT + STORE METADATA)
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                   ProductPurchaseOrder                                   │
│  Status: packing                                                         │
│                                                                          │
│  metadata: {                                                             │
│    transfer_batches: {                                                   │
│      "item_123": [                                                       │
│        {quantity: 60, batch: "B001", expiry: "2026-12-31", value: 1000},│
│        {quantity: 40, batch: "B002", expiry: "2027-01-15", value: 1000} │
│      ]                                                                   │
│    }                                                                     │
│  }                                                                       │
└─────────────────────────────────────────────────────────────────────────┘
                              │
                              │ mark_delivered (READ METADATA + CREATE STOCKS)
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                      CHILD TENANT (Franchisee)                          │
│  Stock Point: Branch Warehouse                                          │
│                                                                          │
│  Product A Stock:                                                       │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 60   │ Batch: B001│ Expiry: 2026-│ Value: │  ← INHERITED  │
│  │                │            │ 12-31        │ 1000   │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 40   │ Batch: B002│ Expiry: 2027-│ Value: │  ← INHERITED  │
│  │                │            │ 01-15        │ 1000   │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
└─────────────────────────────────────────────────────────────────────────┘
```

## MoveOrder Workflow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         TENANT: ABC Branch                              │
│  Source Stock Point: Warehouse A                                        │
│                                                                          │
│  Product X Stock:                                                       │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 70   │ Batch: X001│ Expiry: 2026-│ Value: │               │
│  │                │            │ 06-30        │ 500    │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 30   │ Batch: X002│ Expiry: 2026-│ Value: │               │
│  │                │            │ 08-15        │ 500    │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
└─────────────────────────────────────────────────────────────────────────┘
                              │
                              │ proceed (DEDUCT + STORE METADATA)
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                         MoveOrder                                        │
│  Status: proceed                                                         │
│                                                                          │
│  metadata: {                                                             │
│    transfer_batches: {                                                   │
│      "item_456": [                                                       │
│        {quantity: 70, batch: "X001", expiry: "2026-06-30", value: 500}, │
│        {quantity: 30, batch: "X002", expiry: "2026-08-15", value: 500}  │
│      ]                                                                   │
│    }                                                                     │
│  }                                                                       │
└─────────────────────────────────────────────────────────────────────────┘
                              │
                              │ deliver (READ METADATA + CREATE STOCKS)
                              ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                         TENANT: ABC Branch                              │
│  Destination Stock Point: Warehouse B                                   │
│                                                                          │
│  Product X Stock:                                                       │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 70   │ Batch: X001│ Expiry: 2026-│ Value: │  ← INHERITED  │
│  │                │            │ 06-30        │ 500    │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
│  ┌────────────────┬────────────┬──────────────┬────────┐               │
│  │ Quantity: 30   │ Batch: X002│ Expiry: 2026-│ Value: │  ← INHERITED  │
│  │                │            │ 08-15        │ 500    │               │
│  └────────────────┴────────────┴──────────────┴────────┘               │
└─────────────────────────────────────────────────────────────────────────┘
```

## Key Points

### ✅ Before (Problem)
- Order: Need 100 units
- FIFO deducts: 60 from Batch A + 40 from Batch B
- Creates at destination: **1 stock** with quantity 100 (no batch info)
- **Lost**: Which batches? Which expiry dates?

### ✅ After (Solution)
- Order: Need 100 units
- FIFO deducts: 60 from Batch A + 40 from Batch B
- **Stores metadata**: Array of {qty, batch, expiry, value}
- Creates at destination: **2 stocks** 
  - Stock 1: 60 units, Batch A, Expiry 2026-12-31
  - Stock 2: 40 units, Batch B, Expiry 2027-01-15
- **Preserved**: Exact batch composition

## Service Flow

```
StockOutService (Enhanced)
├─ FIFO: Find stocks ordered by created_at
├─ Loop: Reduce quantity from each stock
├─ Collect: {qty, batch, expiry, value} for each reduction
└─ Return: Array of batch metadata

MarkPackService / ProceedService
├─ Call: StockOutService for each item
├─ Collect: metadata array for each item
├─ Store: order.metadata = {transfer_batches: {item_id => metadata_array}}
└─ Status: approved → packing / draft → proceed

MarkDeliveredService / DeliverService
├─ Read: order.metadata['transfer_batches']
├─ Loop: For each item's batch metadata
│   ├─ Create: Stock with inherited batch/expiry
│   └─ Create: Movement for tracking
└─ Status: packing → delivered / proceed → delivered
```

## Database Structure

```sql
-- orders table
CREATE TABLE orders (
  id bigint PRIMARY KEY,
  tenant_id bigint NOT NULL,
  status varchar NOT NULL,
  metadata jsonb DEFAULT '{}' NOT NULL,  -- ← NEW COLUMN
  -- ... other columns ...
);

CREATE INDEX index_orders_on_metadata 
  ON orders USING gin (metadata);  -- ← GIN index for JSONB queries

-- Example metadata content:
{
  "transfer_batches": {
    "789": [  -- item_id as string
      {
        "quantity": 60,
        "batch_number": "B001",
        "expired_date": "2026-12-31",
        "value": 1000
      },
      {
        "quantity": 40,
        "batch_number": "B002",
        "expired_date": "2027-01-15",
        "value": 1000
      }
    ]
  }
}
```

## Benefits at a Glance

| Aspect | Before | After |
|--------|--------|-------|
| Batch Tracking | ❌ Lost | ✅ Preserved |
| Multiple Batches | ❌ Merged into one | ✅ Separate stocks |
| Expiry Dates | ❌ Lost | ✅ Inherited |
| FIFO Compliance | ⚠️ Partial | ✅ Full |
| Audit Trail | ⚠️ Incomplete | ✅ Complete |
| Stock Value | ⚠️ Average | ✅ Exact per batch |
| Code Duplication | ❌ High | ✅ Universal pattern |

