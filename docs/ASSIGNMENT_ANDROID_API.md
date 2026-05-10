# Assignment API - Flutter Implementation Guide

## Base URL
```
/api/v1/assignments
```

---

## Authentication
All endpoints require Bearer token authentication:
```
Authorization: Bearer {token}
```

---

## Business Context

Assignments are **scheduled visit tasks** for sales personnel. The system auto-generates recurring assignments and supports manual creation for ad-hoc tasks. **Delivery = Sale** — visiting an outlet completes the assignment and enqueues the next cycle automatically.

### Assignment Types

| Type | Code | Role | Description |
|------|------|------|-------------|
| Retention | `retention` | SalesMaintain | Monthly routine check — auto-created, recurring |
| Follow Up | `follow_up` | SalesMaintain | Immediate task from rejected outlet — auto-created, one-time |
| Debt Collection | `debt_collection` | SalesMaintain | Manual from Tenant View — HQ creates when outlet has unpaid invoices |
| Delivery | `delivery` | SalesDelivery | Scheduled delivery — auto-created based on outlet's `order_day` / `order_period` |

### Role Visibility

| User Type (STI) | Sees Types | Scope |
|-----------------|------------|-------|
| `SalesMaintain` | `retention`, `follow_up`, `debt_collection` | All assigned areas (many) |
| `SalesDelivery` | `delivery` | Single assigned area |

### Status Flow

```
                    ┌──────────┐
         ┌─────────│ pending  │─────────┐
         │         └──────────┘         │
         │              │               │
    (user visits)       │          (expired_at passed)
         │              │               │
         ▼              │               ▼
   ┌───────────┐        │         ┌──────────┐
   │ completed │        │         │ expired  │──── (user can still visit)
   └───────────┘        │         └──────────┘           │
         │              │                                │
         │         (cancelled                       (user visits)
   (auto-enqueue        │  by HQ)                        │
    next cycle)         │                                ▼
         │              ▼                          ┌───────────┐
         │        ┌───────────┐                    │ completed │
         │        │ cancelled │                    └───────────┘
         │        └───────────┘
         ▼
   ┌──────────────────────┐
   │ Next assignment auto │
   │ created (retention/  │
   │ delivery only)       │
   └──────────────────────┘
```

**Visitable statuses**: `pending`, `in_progress`, `expired` — the app should allow visit action for these.

**Terminal statuses**: `completed`, `cancelled` — read-only.

---

## Data Models

### AssignmentListResponse (Index — grouped)

**Note:** Completed assignments are excluded from all groups in the list endpoint.

```dart
@JsonSerializable(fieldRename: FieldRename.snake)
class AssignmentListResponse {
  final List<AssignmentSummary> expireds;
  final List<AssignmentSummary> todays;
  final List<AssignmentSummary> tomorrows;
  final PaginatedAssignments nextAssignments;

  AssignmentListResponse({
    required this.expireds,
    required this.todays,
    required this.tomorrows,
    required this.nextAssignments,
  });

  factory AssignmentListResponse.fromJson(Map<String, dynamic> json) =>
      _$AssignmentListResponseFromJson(json);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class PaginatedAssignments {
  final PaginationMeta meta;
  final List<AssignmentSummary> data;

  PaginatedAssignments({required this.meta, required this.data});

  factory PaginatedAssignments.fromJson(Map<String, dynamic> json) =>
      _$PaginatedAssignmentsFromJson(json);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class PaginationMeta {
  final int perPage;
  final int currentPage;
  final int? nextPage;
  final int? prevPage;
  final int totalPage;
  final int totalData;

  PaginationMeta({
    required this.perPage,
    required this.currentPage,
    this.nextPage,
    this.prevPage,
    required this.totalPage,
    required this.totalData,
  });

  factory PaginationMeta.fromJson(Map<String, dynamic> json) =>
      _$PaginationMetaFromJson(json);
}
```

### AssignmentSummary (each item in groups)
```dart
@JsonSerializable(fieldRename: FieldRename.snake)
class AssignmentSummary {
  final int id;
  final int? userId;
  final int outletId;
  final String outletName;
  final int areaId;
  final String areaName;
  final String assignmentType;    // "retention" | "follow_up" | "debt_collection" | "delivery"
  final String status;            // "pending" | "in_progress" | "completed" | "cancelled" | "expired"
  final String scheduledDate;     // "2026-02-15" (ISO date)
  final int assignmentOrder;      // sort order within the day
  final String? expiredAt;        // ISO datetime
  final String? visitedAt;        // ISO datetime
  final String? completedAt;      // ISO datetime
  final String? visitedLat;       // decimal string e.g. "-6.200000"
  final String? visitedLong;      // decimal string e.g. "106.816666"
  final String? outletLat;        // outlet GPS latitude
  final String? outletLong;       // outlet GPS longitude

  AssignmentSummary({required this.id, this.userId, required this.outletId, ...});

  factory AssignmentSummary.fromJson(Map<String, dynamic> json) =>
      _$AssignmentSummaryFromJson(json);
}
```

### Assignment (Show — detailed)
```dart
@JsonSerializable(fieldRename: FieldRename.snake)
class AssignmentDetail {
  final int id;
  final int? userId;
  final int outletId;
  final String outletName;
  final int areaId;
  final String areaName;
  final int tenantId;
  final String assignmentType;
  final String status;
  final String scheduledDate;
  final int assignmentOrder;
  final String? expiredAt;
  final String? visitedAt;
  final String? completedAt;
  final String? visitedLat;
  final String? visitedLong;
  final String? outletLat;
  final String? outletLong;
  final String? outletAddress;
  final String? notes;
  final String createdAt;
  final String updatedAt;
  final UserInfo? user;           // nested user object
  final OutletInfo? outlet;       // nested outlet object
  final AreaInfo? area;           // nested area object

  AssignmentDetail({required this.id, this.userId, required this.outletId, ...});

  factory AssignmentDetail.fromJson(Map<String, dynamic> json) =>
      _$AssignmentDetailFromJson(json);
}
```

---

## Endpoints

### 1. List Assignments (Grouped)

```
GET /api/v1/assignments
```

Returns assignments grouped into 4 buckets. Each group is ordered by `scheduled_date` ASC, then `assignment_order` ASC. Only `next_assignments` is paginated.

**Note:** Completed assignments are excluded from all groups.

| Group | Description |
|-------|-------------|
| `expireds` | All expired assignments (excluding completed) |
| `todays` | Today's assignments (excluding expired and completed) |
| `tomorrows` | Tomorrow's assignments (excluding expired and completed) |
| `next_assignments` | Future assignments after tomorrow (excluding expired and completed, **paginated**) |

#### Query Parameters

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `type` | string | No | All visible | Filter: `retention`, `follow_up`, `debt_collection`, `delivery` |
| `outlet_id` | integer | No | All | Filter by specific outlet |
| `area_id` | integer | No | All | Filter by specific area |
| `page` | integer | No | 1 | Page number for `next_assignments` |
| `per_page` | integer | No | 15 | Items per page for `next_assignments` |

#### Example Request
```http
GET /api/v1/assignments?type=retention&page=1&per_page=10
Authorization: Bearer {token}
```

#### Example Response (200)
```json
{
  "expireds": [
    {
      "id": 40,
      "user_id": null,
      "outlet_id": 10,
      "outlet_name": "Toko Maju Jaya",
      "area_id": 3,
      "area_name": "Jakarta Selatan",
      "assignment_type": "retention",
      "status": "expired",
      "scheduled_date": "2026-02-05",
      "assignment_order": 0,
      "expired_at": "2026-02-05T23:59:59.999+07:00",
      "visited_at": null,
      "completed_at": null,
      "visited_lat": null,
      "visited_long": null,
      "outlet_lat": "-6.200000",
      "outlet_long": "106.816666"
    }
  ],
  "todays": [
    {
      "id": 42,
      "user_id": null,
      "outlet_id": 10,
      "outlet_name": "Toko Maju Jaya",
      "area_id": 3,
      "area_name": "Jakarta Selatan",
      "assignment_type": "retention",
      "status": "pending",
      "scheduled_date": "2026-02-09",
      "assignment_order": 0,
      "expired_at": "2026-02-09T23:59:59.999+07:00",
      "visited_at": null,
      "completed_at": null,
      "visited_lat": null,
      "visited_long": null,
      "outlet_lat": "-6.200000",
      "outlet_long": "106.816666"
    }
  ],
  "tomorrows": [
    {
      "id": 43,
      "user_id": null,
      "outlet_id": 11,
      "outlet_name": "Warung Segar",
      "area_id": 3,
      "area_name": "Jakarta Selatan",
      "assignment_type": "follow_up",
      "status": "pending",
      "scheduled_date": "2026-02-10",
      "assignment_order": 1,
      "expired_at": "2026-02-10T23:59:59.999+07:00",
      "visited_at": null,
      "completed_at": null,
      "visited_lat": null,
      "visited_long": null,
      "outlet_lat": "-6.210000",
      "outlet_long": "106.820000"
    }
  ],
  "next_assignments": {
    "meta": {
      "per_page": 15,
      "current_page": 1,
      "next_page": null,
      "prev_page": null,
      "total_page": 1,
      "total_data": 2
    },
    "data": [
      {
        "id": 44,
        "user_id": null,
        "outlet_id": 10,
        "outlet_name": "Toko Maju Jaya",
        "area_id": 3,
        "area_name": "Jakarta Selatan",
        "assignment_type": "retention",
        "status": "pending",
        "scheduled_date": "2026-02-15",
        "assignment_order": 0,
        "expired_at": "2026-02-15T23:59:59.999+07:00",
        "visited_at": null,
        "completed_at": null,
        "visited_lat": null,
        "visited_long": null,
        "outlet_lat": "-6.200000",
        "outlet_long": "106.816666"
      }
    ]
  }
}
```

> **Note**: `expireds`, `todays`, and `tomorrows` are flat arrays (no pagination). Only `next_assignments` has `meta` + `data` pagination structure.

---

### 2. Get Assignment Details

```
GET /api/v1/assignments/{id}
```

#### Path Parameters

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | integer | Yes | Assignment ID |

#### Example Response (200)
```json
{
  "id": 42,
  "user_id": null,
  "outlet_id": 10,
  "outlet_name": "Toko Maju Jaya",
  "area_id": 3,
  "area_name": "Jakarta Selatan",
  "tenant_id": 1,
  "assignment_type": "retention",
  "status": "pending",
  "scheduled_date": "2026-02-15",
  "assignment_order": 0,
  "expired_at": "2026-02-15T23:59:59.999+07:00",
  "visited_at": null,
  "completed_at": null,
  "visited_lat": null,
  "visited_long": null,
  "outlet_lat": "-6.200000",
  "outlet_long": "106.816666",
  "outlet_address": "Jl. Sudirman No. 123, Jakarta Selatan",
  "notes": null,
  "created_at": "2026-02-01T08:00:00.000+07:00",
  "updated_at": "2026-02-01T08:00:00.000+07:00",
  "user": null,
  "outlet": {
    "id": 10,
    "name": "Toko Maju Jaya",
    "address": "Jl. Sudirman No. 123"
  },
  "area": {
    "id": 3,
    "name": "Jakarta Selatan"
  }
}
```

---

### 3. Visit Assignment (GPS-validated)

```
POST /api/v1/assignments/{id}/visit
```

Records a visit for the assignment. **GPS validation**: must be within **50 meters** of the outlet. On success, the assignment is marked `completed` and the next cycle is auto-enqueued for recurring types (`retention`, `delivery`).

#### Path Parameters

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | integer | Yes | Assignment ID |

#### Request Body

```json
{
  "lat": -6.200000,
  "long": 106.816666,
  "notes": "Outlet aktif, stok cukup"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `lat` | float | No* | Visitor's GPS latitude |
| `long` | float | No* | Visitor's GPS longitude |
| `notes` | string | No | Free text visit notes |

> **\*GPS is optional** — if omitted, proximity check is skipped. But if provided, must be within 50m of outlet.

#### Success Response (200)
```json
{
  "id": 42,
  "user_id": 5,
  "outlet_id": 10,
  "outlet_name": "Toko Maju Jaya",
  "area_id": 3,
  "area_name": "Jakarta Selatan",
  "tenant_id": 1,
  "assignment_type": "retention",
  "status": "completed",
  "scheduled_date": "2026-02-15",
  "assignment_order": 0,
  "expired_at": "2026-02-15T23:59:59.999+07:00",
  "visited_at": "2026-02-15T14:30:00.000+07:00",
  "completed_at": "2026-02-15T14:30:00.000+07:00",
  "visited_lat": "-6.200000",
  "visited_long": "106.816666",
  "outlet_lat": "-6.200000",
  "outlet_long": "106.816666",
  "outlet_address": "Jl. Sudirman No. 123, Jakarta Selatan",
  "notes": "Outlet aktif, stok cukup",
  "created_at": "2026-02-01T08:00:00.000+07:00",
  "updated_at": "2026-02-15T14:30:00.000+07:00",
  "user": { "id": 5, "username": "sales01" },
  "outlet": { "id": 10, "name": "Toko Maju Jaya" },
  "area": { "id": 3, "name": "Jakarta Selatan" }
}
```

#### Error Responses

**422 — Assignment already completed/cancelled**
```json
{
  "error": "Assignment sudah completed, tidak bisa di-visit"
}
```

**422 — GPS too far from outlet**
```json
{
  "error": "Lokasi terlalu jauh dari outlet. Jarak Anda 1100m (maks 50m)"
}
```

**401 — Unauthorized**
```json
{
  "error": "You need to sign in or sign up before continuing."
}
```

---

### 4. Assignment Completion via Other Endpoints

Besides the dedicated `visit` endpoint, assignments can also be completed by passing `assignment_id` as an **optional parameter** to specific business-action endpoints. When the main action succeeds, the assignment is automatically marked `completed`.

#### How it works

1. The Flutter app navigates from an assignment card to the relevant action screen (e.g., outlet edit, payment, delivery).
2. After the action succeeds (outlet updated, payment created, DO published), pass the `assignment_id` along with the request.
3. The backend completes the assignment and enqueues the next cycle for recurring types.

#### Supported Endpoints

| Endpoint | Method | Assignment Type(s) | Trigger |
|----------|--------|-------------------|---------|
| `/api/v1/outlets/{id}` | `PATCH` | `retention`, `follow_up` | SM visits outlet → updates outlet data |
| `/api/v1/payments` | `POST` | `debt_collection` | SM collects payment at outlet |
| `/api/v1/outlets/{outlet_id}/delivery_orders/{id}/publish` | `POST` | `delivery` | SD publishes delivery order |

#### Parameter

Simply add `assignment_id` to the request body or params:

```json
// Example: PATCH /api/v1/outlets/10
{
  "name": "Updated Outlet Name",
  "assignment_id": 42
}
```

```json
// Example: POST /api/v1/payments
{
  "outlet_id": 10,
  "amount": 50000,
  "payment_method": "cash",
  "assignment_id": 55
}
```

```json
// Example: POST /api/v1/outlets/10/delivery_orders/7/publish
{
  "assignment_id": 73
}
```

#### Validation Rules

| Rule | Response |
|------|----------|
| `assignment_id` is blank/missing | No-op — the main action proceeds normally, no assignment touched |
| Assignment type doesn't match endpoint | `422` — `"Assignment type X cannot be completed from this endpoint"` |
| Assignment already `completed`/`cancelled` | `422` — `"Assignment already completed"` |
| Assignment doesn't exist | `404` |

> **Important:** If the main action succeeds but assignment completion fails (wrong type, already completed), the response is `422` and the main action's changes are **NOT rolled back**. The outlet is still updated / payment still created — only the assignment status remains unchanged.

#### Flutter Integration Pattern

```dart
/// In your outlet update repository:
Future<Outlet> updateOutlet(int id, Map<String, dynamic> data, {int? assignmentId}) async {
  if (assignmentId != null) {
    data['assignment_id'] = assignmentId;
  }
  final response = await dio.patch('/api/v1/outlets/$id', data: data);
  return Outlet.fromJson(response.data);
}

/// In your payment repository:
Future<Payment> createPayment(Map<String, dynamic> data, {int? assignmentId}) async {
  if (assignmentId != null) {
    data['assignment_id'] = assignmentId;
  }
  final response = await dio.post('/api/v1/payments', data: data);
  return Payment.fromJson(response.data);
}

/// In your delivery order repository:
Future<DeliveryOrder> publishOrder(int outletId, int orderId, {int? assignmentId}) async {
  final data = assignmentId != null ? {'assignment_id': assignmentId} : <String, dynamic>{};
  final response = await dio.post(
    '/api/v1/outlets/$outletId/delivery_orders/$orderId/publish',
    data: data,
  );
  return DeliveryOrder.fromJson(response.data);
}
```

#### Recommended UX Flow

```
Assignment List → Tap "Retention" card for Outlet X
  → Navigate to Outlet Edit screen (pass assignment_id)
    → User updates outlet data → Save (PATCH with assignment_id)
      → Backend: update outlet ✓ + complete assignment ✓
        → Return to assignment list (assignment now shows "completed")
```

---

### 5. Validate GPS Distance to Outlet

A lightweight endpoint to check whether the user's GPS position is within range of an outlet — **without** scanning a QR code. Useful for pre-flight checks before submitting an action (e.g., show a warning if too far).

```
POST /api/v1/locations/validate_distance
```

#### Request Body

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `lat` | float | ✅ | User's current GPS latitude |
| `long` | float | ✅ | User's current GPS longitude |
| `outlet_id` | integer | ✅ | Outlet to validate against (coordinates looked up from DB) |

Toleransi default: **100 m** (tetap).

```json
{
  "lat": -6.2088,
  "long": 106.8456,
  "outlet_id": 42
}
```

#### Responses

**200 — Distance validated**
```json
{
  "distance_meters": 12.34,
  "within_range": true,
  "tolerance_meters": 100.0
}
```

**404 — Outlet not found**
```json
{
  "error": "Outlet not found"
}
```

**422 — Missing parameters**
```json
{
  "error": "lat, long, outlet_id are required"
}
```

**401 — Unauthorized**
```json
{
  "error": "You need to sign in or sign up before continuing."
}
```

#### Flutter Usage

```dart
/// In your location repository:
Future<DistanceResult> validateDistance({
  required double lat,
  required double lng,
  required int outletId,
}) async {
  final response = await dio.post('/api/v1/locations/validate_distance', data: {
    'lat': lat,
    'long': lng,
    'outlet_id': outletId,
  });
  return DistanceResult.fromJson(response.data);
}

class DistanceResult {
  final double distanceMeters;
  final bool withinRange;
  final double toleranceMeters;

  DistanceResult({required this.distanceMeters, required this.withinRange, required this.toleranceMeters});

  factory DistanceResult.fromJson(Map<String, dynamic> json) => DistanceResult(
    distanceMeters: (json['distance_meters'] as num).toDouble(),
    withinRange: json['within_range'] as bool,
    toleranceMeters: (json['tolerance_meters'] as num).toDouble(),
  );
}
```

> **Tip**: Use this endpoint as a pre-check before submitting actions. If `within_range` is `false`, show a confirmation dialog: _"Anda ${distance_meters.toStringAsFixed(0)}m dari outlet. Lanjutkan?"_

---

## Flutter Implementation Guide

### 1. Main Screen (Grouped List)

The primary UI is a **sectioned list** showing assignments grouped by urgency.

#### Recommended Packages

| Package | Purpose |
|---------|----------|
| `dio` | HTTP client with interceptors |
| `json_serializable` | JSON ↔ Dart model codegen |
| `geolocator` | GPS location access |
| `flutter_riverpod` or `bloc` | State management |
| `intl` | Date formatting |

#### Recommended Architecture

The primary UI is a **vertical scrollable list** with 4 sections matching the API groups.

```
┌──────────────────────────────────────────────┐
│  [ All ] [ Retention ] [ Follow Up ] [ DC ]  │ ← type filter tabs
├──────────────────────────────────────────────┤
│                                              │
│ ⚠️ EXPIRED (2)                               │
│ ┌──────────────────────────────────────────┐ │
│ │ 🔴 Retention    │ Toko Lama      expired │ │
│ └──────────────────────────────────────────┘ │
│ ┌──────────────────────────────────────────┐ │
│ │ 🔴 Debt Collect │ Warung Maju    expired │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ 📅 HARI INI — 9 Feb 2026 (2)                │
│ ┌──────────────────────────────────────────┐ │
│ │ 🔵 Retention    │ Toko Maju Jaya pending │ │
│ └──────────────────────────────────────────┘ │
│ ┌──────────────────────────────────────────┐ │
│ │ 🟡 Follow Up    │ Warung Segar   pending │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ 📅 BESOK — 10 Feb 2026 (1)                  │
│ ┌──────────────────────────────────────────┐ │
│ │ 🔵 Retention    │ Toko Baru      pending │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ 📋 MENDATANG (15)                            │
│ ┌──────────────────────────────────────────┐ │
│ │ 🟢 Delivery     │ Toko ABC       pending │ │
│ │ 15 Feb 2026     │ Jakarta Selatan        │ │
│ └──────────────────────────────────────────┘ │
│ ┌──────────────────────────────────────────┐ │
│ │ 🔵 Retention    │ Toko XYZ       pending │ │
│ │ 20 Feb 2026     │ Jakarta Selatan        │ │
│ └──────────────────────────────────────────┘ │
│          [ Load More ... ]                   │
└──────────────────────────────────────────────┘
```

#### Color Coding (Suggested)

**By assignment type:**
| Type | Color | Icon Suggestion |
|------|-------|-----------------|
| `retention` | 🔵 Blue | `ic_refresh` / routine |
| `follow_up` | 🟡 Yellow/Amber | `ic_replay` / follow-up |
| `debt_collection` | 🔴 Red | `ic_payment` / money |
| `delivery` | 🟢 Green | `ic_local_shipping` / truck |

**By status:**
| Status | Badge / Style |
|--------|---------------|
| `pending` | Default (full color) |
| `in_progress` | Pulsing / highlighted |
| `completed` | Muted / strikethrough / checkmark overlay |
| `expired` | Dimmed + warning icon ⚠️ (still tappable!) |
| `cancelled` | Greyed out, non-interactive |

#### Data Loading Strategy

```dart
// Fetch grouped assignments — single API call populates all sections
Future<void> loadAssignments({String? type, int page = 1}) async {
  final response = await assignmentRepository.getAssignments(
    type: type,
    page: page,
  );
  // response.expireds  → List<AssignmentSummary>  (show at top as warnings)
  // response.todays    → List<AssignmentSummary>  (primary section)
  // response.tomorrows → List<AssignmentSummary>  (preview section)
  // response.nextAssignments.data → List<AssignmentSummary>  (scrollable, load more)
  // response.nextAssignments.meta → pagination info
}
```

> **Important**: The response is pre-grouped by the server. No client-side grouping needed.

#### Tab/Filter Strategy

For `SalesMaintain`, show type-filter tabs at the top:
```
[ All ] [ Retention ] [ Follow Up ] [ Debt Collection ]
```

For `SalesDelivery`, no tabs needed (only `delivery` type visible).

Use the `type` query param for server-side filtering. Changing the tab re-fetches the grouped data.

---

### 2. Assignment Detail Screen

Tapping an assignment card opens the detail screen.

```
┌──────────────────────────────────────────────┐
│ ← Assignment Detail                          │
├──────────────────────────────────────────────┤
│ 🔵 Retention                                 │
│ Status: pending                              │
│                                              │
│ ┌──────────────────────────────────────────┐ │
│ │ 📍 Toko Maju Jaya                       │ │
│ │    Jl. Sudirman No. 123, Jakarta Selatan │ │
│ │    Area: Jakarta Selatan                 │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ 📅 Jadwal: 15 Feb 2026                       │
│ ⏰ Expired: 15 Feb 2026, 23:59               │
│ 📝 Notes: -                                  │
│                                              │
│ ┌──────────────────────┐                     │
│ │  🗺️ Map Preview      │  ← show outlet     │
│ │  (outlet location)   │     on map          │
│ └──────────────────────┘                     │
│                                              │
│ ┌──────────────────────────────────────────┐ │
│ │        ✅  KUNJUNGI (Visit)              │ │
│ └──────────────────────────────────────────┘ │
└──────────────────────────────────────────────┘
```

**Show/hide Visit button logic:**
```dart
bool canVisit(AssignmentDetail assignment) {
  return ['pending', 'in_progress', 'expired'].contains(assignment.status);
}
```

---

### 3. Visit Flow (GPS Validation)

When user taps **KUNJUNGI**:

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│ 1. Get GPS      │ ──► │ 2. Show confirm │ ──► │ 3. POST /visit  │
│    location     │     │    dialog       │     │    with GPS     │
└─────────────────┘     └─────────────────┘     └─────────────────┘
                                                       │
                                              ┌────────┴────────┐
                                              │                 │
                                           200 OK           422 Error
                                              │                 │
                                              ▼                 ▼
                                        ┌───────────┐   ┌────────────┐
                                        │ Success!  │   │ Show error │
                                        │ Navigate  │   │ message    │
                                        │ back      │   └────────────┘
                                        └───────────┘
```

#### GPS Implementation

```dart
// 1. Request location permission (geolocator package)
// 2. Get current location with high accuracy
// 3. Send to API

Future<void> visitAssignment(int assignmentId, {String? notes}) async {
  // Get current GPS
  final position = await Geolocator.getCurrentPosition(
    desiredAccuracy: LocationAccuracy.high,
  );

  try {
    final response = await assignmentRepository.visitAssignment(
      id: assignmentId,
      lat: position.latitude,    // nullable — API allows without GPS
      long: position.longitude,
      notes: notes,
    );
    // Success: assignment is now completed
    // Navigate back to calendar, refresh data
  } on DioException catch (e) {
    if (e.response?.statusCode == 422) {
      final error = e.response?.data['error'] as String?;
      // Show: "Lokasi terlalu jauh dari outlet. Jarak Anda 1100m (maks 50m)"
      // OR: "Assignment sudah completed, tidak bisa di-visit"
      showErrorDialog(error ?? 'Terjadi kesalahan');
    }
  }
}
```

#### GPS Proximity Rules

| Scenario | Behavior |
|----------|----------|
| GPS provided & within 50m | ✅ Visit succeeds |
| GPS provided & beyond 50m | ❌ 422 error with distance message |
| GPS not provided (null) | ✅ Visit succeeds (proximity check skipped) |
| Outlet has no GPS coordinates | ✅ Visit succeeds (proximity check skipped) |

> **Recommendation**: Always attempt to get GPS. If location services are unavailable, allow visit without GPS (graceful degradation). The API handles this.

#### Notes Input

Show an optional text field before confirming:
```
┌──────────────────────────────────────────────┐
│ Kunjungi Outlet?                             │
│                                              │
│ 📍 Lokasi Anda: -6.200000, 106.816666       │
│ 📏 Jarak ke outlet: ~15m ✅                  │
│                                              │
│ Catatan (opsional):                          │
│ ┌──────────────────────────────────────────┐ │
│ │ Stok masih cukup, pemilik aktif         │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│    [ Batal ]              [ Kunjungi ✅ ]    │
└──────────────────────────────────────────────┘
```

---

### 4. Expired Assignments Handling

Expired assignments are **still visitable**. The app should:
1. Show expired assignments with a warning badge (⚠️)
2. Still allow the Visit action
3. After visiting, status changes to `completed` (same as pending → completed)

```dart
// Expired is visitable — don't disable the visit button!
final isVisitable = ['pending', 'in_progress', 'expired'].contains(status);
final isExpired = status == 'expired';

// Show warning text for expired
if (isExpired) {
  showWarningBanner('Assignment ini sudah melewati jadwal');
}
```

---

### 5. Dio Repository Definition

```dart
class AssignmentRepository {
  final Dio _dio;

  AssignmentRepository(this._dio);

  /// GET /api/v1/assignments — grouped response
  Future<AssignmentListResponse> getAssignments({
    String? type,
    int? outletId,
    int? areaId,
    int? page,
    int? perPage,
  }) async {
    final response = await _dio.get('/api/v1/assignments', queryParameters: {
      if (type != null) 'type': type,
      if (outletId != null) 'outlet_id': outletId,
      if (areaId != null) 'area_id': areaId,
      if (page != null) 'page': page,
      if (perPage != null) 'per_page': perPage,
    });
    return AssignmentListResponse.fromJson(response.data);
  }

  /// GET /api/v1/assignments/:id
  Future<AssignmentDetail> getAssignmentDetail(int id) async {
    final response = await _dio.get('/api/v1/assignments/$id');
    return AssignmentDetail.fromJson(response.data);
  }

  /// POST /api/v1/assignments/:id/visit
  Future<AssignmentDetail> visitAssignment({
    required int id,
    double? lat,
    double? long,
    String? notes,
  }) async {
    final response = await _dio.post('/api/v1/assignments/$id/visit', data: {
      if (lat != null) 'lat': lat,
      if (long != null) 'long': long,
      if (notes != null) 'notes': notes,
    });
    return AssignmentDetail.fromJson(response.data);
  }
}
```

---

### 6. Offline / Edge Case Considerations

| Scenario | Recommended Behavior |
|----------|---------------------|
| No internet on calendar load | Show cached data from last successful fetch |
| No internet on visit | Queue visit locally, sync when online |
| GPS timeout | Show option to proceed without GPS |
| Same assignment visited twice | API returns 422 "sudah completed" — show friendly message |
| Month with no assignments | Show empty state: "Tidak ada tugas bulan ini" |
| Assignment type not recognized | Fallback to generic styling (grey) |

---

### 7. Key Differences from Other APIs

| Feature | Assignments API | Other APIs (e.g. Delivery Orders) |
|---------|----------------|-----------------------------------|
| Response format | Grouped object: `expireds`, `todays`, `tomorrows`, `next_assignments` | `{ data: [...], meta: { pagination } }` |
| Pagination | Only `next_assignments` is paginated | Fully paginated |
| Data scope | Auto-filtered by user role | Manual scope selection |
| Section-based | ✅ Pre-grouped by urgency | ❌ Flat list |
| GPS validation | ✅ 50m proximity check | ❌ No GPS validation |

---

### 8. Testing Checklist

- [ ] **Grouped response loads** — response has `expireds`, `todays`, `tomorrows`, `next_assignments` keys
- [ ] **Expireds section** — shows all expired assignments regardless of date
- [ ] **Todays section** — shows today's non-expired assignments
- [ ] **Tomorrows section** — shows tomorrow's non-expired assignments
- [ ] **Next assignments pagination** — `page` param loads more future assignments
- [ ] **Type filter** — `?type=retention` filters across all 4 groups
- [ ] **Assignment detail** — tapping a card shows full details with outlet map
- [ ] **Visit success** — GPS within range → 200 → status becomes `completed`
- [ ] **Visit GPS error** — GPS too far → 422 → shows distance error message
- [ ] **Visit expired** — expired assignment → still visitable → 200 success
- [ ] **Visit already done** — completed assignment → 422 → shows "sudah completed"
- [ ] **No GPS fallback** — location unavailable → visit without lat/long → 200 success
- [ ] **Empty state** — no assignments → all groups return empty arrays
- [ ] **Role-based types** — SalesMaintain sees retention/follow_up/debt_collection; SalesDelivery sees delivery only
- [ ] **Unauthorized** — expired token → 401 → redirect to login
- [ ] **Outlet update + retention completion** — PATCH outlet with `assignment_id` → retention/follow_up completed
- [ ] **Payment + debt_collection completion** — POST payment with `assignment_id` → debt_collection completed
- [ ] **DO publish + delivery completion** — POST publish with `assignment_id` → delivery completed
- [ ] **Wrong type rejection** — pass delivery assignment_id to outlet update → 422 error
- [ ] **Already completed rejection** — pass completed assignment_id → 422 error
- [ ] **Distance validate — within range** — POST validate_distance with nearby lat/long + outlet_id → `within_range: true`
- [ ] **Distance validate — out of range** — POST validate_distance with far lat/long → `within_range: false`, distance shown
- [ ] **Distance validate — outlet not found** — POST with invalid outlet_id → 404
- [ ] **Distance validate — missing params** — POST without lat/long/outlet_id → 422
