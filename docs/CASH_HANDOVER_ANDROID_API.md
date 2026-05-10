# Cash Handover API — Android Implementation Guide

## Base URL
```
/api/v1/cash_handovers
```

## Authentication
All endpoints require Bearer token:
```
Authorization: Bearer {token}
```

---

## Business Context

### Debt Balance System
Every sales user has a **`debt_balance`** — the total cash they owe to the company.

**Debt increases when:**
- Sales collects a cash payment from an outlet (automatic via Payment callback)
- Sales receives a cash handover from another sales user (S2S)

**Debt decreases when:**
- Sales sends a cash handover to another sales user (S2S)
- Sales sends a cash handover to the company (Transfer — approved by TenantUser)

**TenantUser (admin)** is the **end-point** — cash deposited to them is considered returned to the company. Their `debt_balance` does NOT increase when they receive transfers.

**Overdraft is blocked**: A handover cannot be approved if the sender's `debt_balance` is less than the `amount_handed_over`.

---

## Workflow Overview

### Two Handover Types

```
┌──────────────────────────────────────────────────────────────────────┐
│ 1. SALES-TO-SALES (sales_to_sales) — Mutual QR Verification        │
│    Field handover between two sales users                           │
│                                                                      │
│    Step 1: Sender scans Receiver's QR → Creates handover (pending)  │
│    Step 2: Receiver scans Sender's QR → Approves handover           │
│                                                                      │
│    ┌──────────┐         ┌──────────┐         ┌───────────┐          │
│    │  Sender  │ create  │  Pending │ approve │ Confirmed │          │
│    │ scans    │────────→│          │────────→│           │          │
│    │ receiver │         │          │         │           │          │
│    └──────────┘         └──────────┘         └───────────┘          │
│     by sender            stored              by receiver             │
│     (QR=receiver)                            (QR=sender)             │
│                                                                      │
│    On confirmation:                                                  │
│      sender.debt_balance   -= amount                                │
│      receiver.debt_balance += amount                                │
└──────────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────────────┐
│ 2. TRANSFER (transfer) — No QR, Admin Approval                     │
│    Sales user returns cash to the company                           │
│                                                                      │
│    Step 1: Sender creates transfer (no scan, no receiver)           │
│    Step 2: Any TenantUser (admin) approves via web dashboard        │
│                                                                      │
│    ┌──────────┐         ┌──────────┐         ┌───────────┐          │
│    │  Sender  │ create  │  Pending │ approve │ Confirmed │          │
│    │ creates  │────────→│ (no recv)│────────→│ (admin =  │          │
│    │          │         │          │         │  receiver) │          │
│    └──────────┘         └──────────┘         └───────────┘          │
│     no QR needed         receiver=nil        by TenantUser           │
│                                                                      │
│    On confirmation:                                                  │
│      sender.debt_balance -= amount                                  │
│      admin becomes receiver (no debt increase for admin)            │
└──────────────────────────────────────────────────────────────────────┘
```

### Who Does What

| Action | sales_to_sales | transfer |
|--------|---------------|----------|
| **Creates** | Sender (scans receiver QR) | Sender (no scan) |
| **Approves** | Receiver (scans sender QR) | Any TenantUser (web dashboard) |
| **QR on create** | Receiver's QR | None |
| **QR on approve** | Sender's QR | None |
| **Receiver set** | At creation | At approval (admin) |

---

## Data Models

### CashHandover (Index — List)
```kotlin
data class CashHandover(
    val id: Int,
    val handoverType: String,          // "sales_to_sales" or "transfer"
    val amountHandedOver: Long,         // Physical cash amount
    val senderDebtSnapshot: Long,       // Sender's debt_balance at creation time
    val status: String,                 // "pending" or "confirmed"
    val note: String?,
    val createdAt: String,
    val sender: UserSummary,
    val receiver: UserSummary?          // null for pending transfers
)

data class UserSummary(
    val id: Int,
    val name: String
)
```

### CashHandover (Show — Detail)
```kotlin
data class CashHandoverDetail(
    val id: Int,
    val tenantId: Int,
    val handoverType: String,
    val senderId: Int,
    val receiverId: Int?,               // null for pending transfers
    val amountHandedOver: Long,
    val senderDebtSnapshot: Long,
    val status: String,
    val note: String?,
    val verifiedAt: String?,            // null until confirmed
    val createdAt: String,
    val updatedAt: String,
    val sender: UserSummary,
    val receiver: UserSummary?
)
```

### UserPreview (Preview — Pre-creation scan result)
```kotlin
data class UserPreview(
    val user: UserInfo,
    val debtBalance: Double             // Current debt_balance of the scanned user
)

data class UserInfo(
    val id: Int,
    val name: String,
    val type: String                     // "SalesMaintain", "SalesDelivery", etc.
)
```

### Finance Summary
```kotlin
data class FinanceSummary(
    val debtBalance: Double             // Current user's debt_balance
)
```

---

## Endpoints

### 1. GET `/api/v1/cash_handovers` — List History

Returns handovers where current user is sender OR receiver.

**Query Parameters:**
| Param | Type | Default | Description |
|-------|------|---------|-------------|
| `page` | integer | 1 | Page number |
| `per_page` | integer | 20 | Items per page |

**Response `200`:**
```json
{
  "meta": {
    "pagination": {
      "current_page": 1,
      "total_pages": 1,
      "total_count": 2,
      "per_page": 20
    }
  },
  "data": [
    {
      "id": 1,
      "handover_type": "sales_to_sales",
      "amount_handed_over": 80000,
      "sender_debt_snapshot": 150000,
      "status": "confirmed",
      "note": "Field handover",
      "created_at": "2026-02-11T08:00:00.000Z",
      "sender": { "id": 5, "name": "Sales A" },
      "receiver": { "id": 8, "name": "Sales B" }
    },
    {
      "id": 2,
      "handover_type": "transfer",
      "amount_handed_over": 100000,
      "sender_debt_snapshot": 200000,
      "status": "pending",
      "note": "Daily transfer",
      "created_at": "2026-02-11T09:00:00.000Z",
      "sender": { "id": 5, "name": "Sales A" },
      "receiver": null
    }
  ]
}
```

---

### 2. POST `/api/v1/cash_handovers` — Create Handover

#### 2a. Sales-to-Sales (Sender creates, scans receiver's QR)

**Request Body:**
```json
{
  "handover_type": "sales_to_sales",
  "amount": 80000,
  "qr_code": "receiver_jti_from_qr_scan",
  "note": "Field handover"
}
```

| Field | Required | Description |
|-------|----------|-------------|
| `handover_type` | ✅ | Must be `"sales_to_sales"` |
| `amount` | ✅ | Cash amount being handed over |
| `qr_code` | ✅ | JTI from scanning receiver's QR code |
| `note` | ❌ | Optional note |

**Response `201`:**
```json
{
  "id": 1,
  "handover_type": "sales_to_sales",
  "amount_handed_over": 80000,
  "sender_debt_snapshot": 150000,
  "status": "pending",
  "sender": { "id": 5, "name": "Sales A" },
  "receiver": { "id": 8, "name": "Sales B" },
  "note": "Field handover",
  "verified_at": null,
  "created_at": "2026-02-11T08:00:00.000Z"
}
```

#### 2b. Transfer (Sender creates, NO scan needed)

**Request Body:**
```json
{
  "handover_type": "transfer",
  "amount": 100000,
  "note": "Daily cash return"
}
```

| Field | Required | Description |
|-------|----------|-------------|
| `handover_type` | ✅ | Must be `"transfer"` |
| `amount` | ✅ | Cash amount being returned |
| `qr_code` | ❌ | **Not needed** for transfers |
| `note` | ❌ | Optional note |

**Response `201`:**
```json
{
  "id": 2,
  "handover_type": "transfer",
  "amount_handed_over": 100000,
  "sender_debt_snapshot": 200000,
  "status": "pending",
  "sender": { "id": 5, "name": "Sales A" },
  "receiver": null,
  "note": "Daily cash return",
  "verified_at": null,
  "created_at": "2026-02-11T09:00:00.000Z"
}
```

#### Error Responses `422`:
```json
// Invalid QR code
{ "error": "Invalid QR Code — user not found" }

// Self-handover
{ "error": "Cannot hand over cash to yourself" }

// Invalid type
{ "error": "Invalid handover_type. Must be: sales_to_sales, transfer" }

// Duplicate pending S2S for same pair
{ "error": "Already has a pending handover with this user" }
```

---

### 3. GET `/api/v1/cash_handovers/preview?qr_code=xxx` — Preview Scanned User

Called **before** creating an S2S handover. After scanning the other user's QR, shows their name and current debt_balance.

**Query Parameters:**
| Param | Required | Description |
|-------|----------|-------------|
| `qr_code` | ✅ | JTI from the scanned QR code |

**Response `200`:**
```json
{
  "user": {
    "id": 8,
    "name": "Sales B",
    "type": "SalesDelivery"
  },
  "debt_balance": 150000.0
}
```

**Error Responses `422`:**
```json
{ "error": "Invalid QR Code — user not found" }
{ "error": "Cannot hand over cash to yourself" }
```

---

### 4. GET `/api/v1/cash_handovers/:id` — Show Handover Detail

**Response `200`:**
```json
{
  "id": 1,
  "tenant_id": 1,
  "handover_type": "sales_to_sales",
  "sender_id": 5,
  "receiver_id": 8,
  "amount_handed_over": 80000,
  "sender_debt_snapshot": 150000,
  "status": "confirmed",
  "note": "Field handover",
  "verified_at": "2026-02-11T08:05:00.000Z",
  "created_at": "2026-02-11T08:00:00.000Z",
  "updated_at": "2026-02-11T08:05:00.000Z",
  "sender": { "id": 5, "name": "Sales A" },
  "receiver": { "id": 8, "name": "Sales B" }
}
```

---

### 5. POST `/api/v1/cash_handovers/:id/approve` — Approve Handover

#### 5a. Sales-to-Sales (Receiver approves, scans sender's QR)

**Request Body:**
```json
{
  "qr_code": "sender_jti_from_qr_scan"
}
```

The receiver must scan the **sender's QR code** to verify they're approving the correct handover.

**Response `200`:**
```json
{
  "id": 1,
  "status": "confirmed",
  "verified_at": "2026-02-11T08:05:00.000Z",
  "sender": { "id": 5, "name": "Sales A" },
  "receiver": { "id": 8, "name": "Sales B" }
}
```

#### 5b. Transfer (Admin approves via web — typically not called from Android)

Transfers are normally approved by TenantUser on the web dashboard. If needed from Android:

**Request Body:** (empty or no body needed)

**Error Responses `422`:**
```json
// Not authorized
{ "error": "You are not authorized to approve this handover" }

// Missing QR for S2S
{ "error": "QR code is required to approve sales-to-sales handovers" }

// Wrong QR (scanned user is not the sender)
{ "error": "QR code does not match the sender of this handover" }

// Already confirmed
{ "error": "Handover is not pending" }

// Overdraft
{ "error": "Sender has insufficient debt balance" }
```

---

### 6. GET `/api/v1/sales/finance` — Finance Summary

Returns the current user's `debt_balance`.

**Response `200`:**
```json
{
  "debt_balance": 150000.0
}
```

---

## Android Implementation Flow

### Flow 1: Sales-to-Sales (S2S) — Sender Side

```
1. Sender opens "Hand Over Cash" screen
2. Sender selects "Sales to Sales"
3. Sender taps "Scan QR"
4. Camera opens → scans receiver's QR code → gets JTI
5. App calls GET /preview?qr_code={jti}
6. App shows:
   - Receiver name: "Sales B"
   - Receiver debt: Rp 150,000
7. Sender enters amount (e.g., 80,000) and optional note
8. Sender taps "Create Handover"
9. App calls POST /cash_handovers with:
   { handover_type: "sales_to_sales", amount: 80000, qr_code: "{jti}" }
10. Handover created as "pending"
11. Sender waits for receiver to approve
```

### Flow 2: Sales-to-Sales (S2S) — Receiver Side

```
1. Receiver sees pending handover in list (GET /cash_handovers)
2. Receiver opens the handover detail (GET /cash_handovers/:id)
3. Receiver taps "Approve"
4. Camera opens → scans sender's QR code → gets JTI
5. App calls POST /cash_handovers/:id/approve with:
   { qr_code: "{sender_jti}" }
6. Backend verifies:
   - QR matches the sender of this handover
   - Sender has sufficient debt_balance
7. Handover confirmed:
   - sender.debt_balance -= 80,000
   - receiver.debt_balance += 80,000
```

### Flow 3: Transfer to Company

```
1. Sender opens "Hand Over Cash" screen
2. Sender selects "Transfer"
3. NO QR scanning needed
4. Sender enters amount and optional note
5. Sender taps "Create Transfer"
6. App calls POST /cash_handovers with:
   { handover_type: "transfer", amount: 100000, note: "Daily return" }
7. Transfer created as "pending" (no receiver)
8. Admin approves via web dashboard
9. On approval:
   - sender.debt_balance -= 100,000
   - Admin becomes receiver
```

---

## UI Recommendations

### Create Screen
```
┌─────────────────────────────────┐
│ Cash Handover                    │
│                                  │
│ Type: [Sales to Sales ▼]        │
│                                  │
│ ┌─ For S2S only ─────────────┐  │
│ │ [📷 Scan Receiver QR]      │  │
│ │ → Sales B (Rp 150,000 debt)│  │
│ └────────────────────────────┘  │
│                                  │
│ Amount: [________]               │
│ Note:   [________]               │
│                                  │
│ Your debt balance: Rp 200,000   │
│                                  │
│ [Create Handover]                │
└─────────────────────────────────┘
```

### Approve Screen (S2S — Receiver)
```
┌─────────────────────────────────┐
│ Pending Handover #12             │
│                                  │
│ From: Sales A                    │
│ Amount: Rp 80,000               │
│ Created: 11 Feb 2026 08:00      │
│                                  │
│ To approve, scan sender's QR:   │
│ [📷 Scan Sender QR]             │
│                                  │
│ [Approve Handover]               │
└─────────────────────────────────┘
```

### List Screen
```
┌─────────────────────────────────┐
│ Cash Handover History            │
│                                  │
│ ┌ S2S · Confirmed ────────────┐ │
│ │ → Sales B · Rp 80,000       │ │
│ │ 11 Feb 2026 08:05           │ │
│ └────────────────────────────┘ │
│                                  │
│ ┌ Transfer · Pending ──────────┐│
│ │ → Company · Rp 100,000      ││
│ │ 11 Feb 2026 09:00           ││
│ │ Waiting for admin approval   ││
│ └────────────────────────────┘ │
└─────────────────────────────────┘
```

---

## Constraints & Validation Rules

| Rule | Description |
|------|-------------|
| **One active S2S per pair** | Only one pending S2S handover allowed per sender→receiver pair |
| **Overdraft blocked** | `sender.debt_balance` must be ≥ `amount_handed_over` at approval time |
| **No self-handover** | Sender and receiver must be different users |
| **Same tenant** | Both parties must belong to the same tenant |
| **Immutable** | No edit or delete — only create and approve |
| **S2S requires QR** | Both creation (receiver QR) and approval (sender QR) require scanning |
| **Transfer: no QR** | No scanning needed for transfers |
| **Transfer: admin approval** | Only TenantUser (admin) can approve transfers |
| **Receiver null for transfer** | Transfer `receiver` is null until admin approves |

---

## Error Handling

All errors return HTTP `422` with:
```json
{ "error": "Human-readable error message" }
```

| Scenario | Error Message |
|----------|--------------|
| Invalid QR | `"Invalid QR Code — user not found"` |
| Self-handover | `"Cannot hand over cash to yourself"` |
| Invalid type | `"Invalid handover_type. Must be: sales_to_sales, transfer"` |
| Duplicate pending S2S | `"Already has a pending handover with this user"` |
| Not authorized to approve | `"You are not authorized to approve this handover"` |
| Missing QR on S2S approve | `"QR code is required to approve sales-to-sales handovers"` |
| Wrong QR on S2S approve | `"QR code does not match the sender of this handover"` |
| Already confirmed | `"Handover is not pending"` |
| Overdraft | `"Sender has insufficient debt balance"` |

---

## Key Differences from Previous Version

| Aspect | Old | New |
|--------|-----|-----|
| **Debt tracking** | `cash_shortage_debt` + computed `current_cash_holding` | Single `debt_balance` column |
| **S2S flow** | Receiver creates → Sender approves | **Sender creates** (scan receiver) → **Receiver approves** (scan sender) |
| **Transfer flow** | Sender scans receiver QR | **No QR** — sender creates, admin approves |
| **Transfer receiver** | Set at creation | Set at approval (admin becomes receiver) |
| **Shortage** | `total_collected_amount - amount_handed_over` | Removed — debt is tracked via `debt_balance` |
| **QR verification** | One-way (on create) | **Mutual** for S2S (create + approve) |
| **Finance endpoint** | Returns `cash_shortage_debt` + `current_cash_holding` | Returns `debt_balance` only |
