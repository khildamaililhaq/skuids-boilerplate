# Reseller Cart & Checkout API — Android Developer Guide

**Base URL:** `https://<host>/api/v2/reseller`  
**Content-Type:** `application/json`  
**Authentication:** Bearer JWT token in the `Authorization` header  
**API Version:** v2  

---

## Table of Contents

1. [Authentication](#1-authentication)
2. [Products](#2-products)
3. [Cart Overview](#3-cart-overview)
4. [Cart Endpoints](#4-cart-endpoints)
   - [GET /cart — View cart](#41-get-cart--view-cart)
   - [DELETE /cart — Clear cart](#42-delete-cart--clear-cart)
   - [POST /cart/items — Add item](#43-post-cartitems--add-item)
   - [PATCH /cart/items/:id — Update quantity](#44-patch-cartitemsid--update-quantity)
   - [DELETE /cart/items/:id — Remove item](#45-delete-cartitemsid--remove-item)
   - [POST /cart/checkout — Checkout](#46-post-cartcheckout--checkout)
5. [Purchase Orders](#5-purchase-orders)
6. [Response Shapes](#6-response-shapes)
7. [Error Handling](#7-error-handling)
8. [Business Rules & Edge Cases](#8-business-rules--edge-cases)
9. [Recommended Android Flow](#9-recommended-android-flow)

---

## 1. Authentication

### POST /login

Obtains a JWT access token and a refresh token.

**Request**
```http
POST /api/v2/reseller/login
Content-Type: application/json

{
  "username": "reseller_user",
  "password": "secret123"
}
```

**Response 200**
```json
{
  "message": "Login successful.",
  "token": "<JWT access token>",
  "refresh_token": "<opaque refresh token>",
  "user": {
    "id": 7,
    "username": "reseller_user",
    "name": "HJ Distributor Bandung",
    "email": "bandung@hj.co.id"
  }
}
```

**Response 401**
```json
{ "error": "Invalid credentials." }
```

> **Android note:** Store the `token` in encrypted SharedPreferences / DataStore. Include it as  
> `Authorization: Bearer <token>` on every subsequent request.  
> The `token` expires; use `/refresh` when you receive a `401`.

---

### POST /refresh

Exchanges a refresh token for a new access token without re-logging in.

**Request**
```http
POST /api/v2/reseller/refresh
Content-Type: application/json

{
  "refresh_token": "<stored refresh token>"
}
```

**Response 200**
```json
{
  "message": "Token refreshed successfully.",
  "token": "<new JWT access token>",
  "user": { ... }
}
```

**Response 401** — refresh token expired or revoked; prompt user to log in again.

---

### DELETE /logout

Invalidates the current token server-side.

```http
DELETE /api/v2/reseller/logout
Authorization: Bearer <token>
```

**Response 200**
```json
{ "message": "Successfully logged out." }
```

---

### GET /check_token

Confirms the stored token is still valid and returns the current user.

```http
GET /api/v2/reseller/check_token
Authorization: Bearer <token>
```

**Response 200** → token valid  
**Response 401** → token expired/invalid

---

## 2. Products

Products are sourced from the reseller's **parent tenant** catalogue. Each product carries the reseller-specific price set in the pricing table.

### GET /products

Returns a paginated list of active products with the reseller's price.

**Request**
```http
GET /api/v2/reseller/products?page=1&per_page=20
Authorization: Bearer <token>
```

**Query parameters**

| Param      | Type    | Default | Description                  |
|------------|---------|---------|------------------------------|
| `page`     | integer | 1       | Page number                  |
| `per_page` | integer | 20      | Items per page (max advised: 50) |

**Response 200**
```json
{
  "data": [
    {
      "id": 3,
      "name": "Teh Botol 250ml",
      "sku": "TB-250",
      "image_url": "/rails/active_storage/blobs/redirect/.../tb250.jpg",
      "reseller_price": 8500.0,
      "is_active": true
    }
  ],
  "meta": {
    "per_page": 20,
    "current_page": 1,
    "next_page": 2,
    "prev_page": null,
    "total_page": 4,
    "total_data": 72
  }
}
```

> `reseller_price` is `null` when no pricing record exists for the reseller's tenant.  
> `image_url` is `null` when no image has been uploaded; otherwise it is a **relative path** —  
> prepend the API base URL to get the full URL (e.g. `https://<host>` + `image_url`).

---

### GET /products/:id

Returns the full detail of a single product.

**Request**
```http
GET /api/v2/reseller/products/3
Authorization: Bearer <token>
```

**Response 200**
```json
{
  "id": 3,
  "name": "Teh Botol 250ml",
  "sku": "TB-250",
  "description": "Teh manis dalam botol 250 ml.",
  "image_url": "/rails/active_storage/blobs/redirect/.../tb250.jpg",
  "reseller_price": 8500.0,
  "is_active": true,
  "created_at": "2025-01-10T08:00:00.000Z",
  "updated_at": "2025-11-20T13:22:00.000Z"
}
```

**Response 404**
```json
{ "error": "Product not found." }
```

---

### GET /products/autocomplete

Lightweight search for a searchable product picker UI.

**Request**
```http
GET /api/v2/reseller/products/autocomplete?term=teh
Authorization: Bearer <token>
```

**Response 200** — array of `{ id, name }` objects (max 5 results).

---

## 3. Cart Overview

| Concept | Detail |
|---|---|
| **One cart per reseller** | There is exactly one *active* cart per user at any time. |
| **Implicit creation** | The cart is created automatically the first time you add an item. |
| **Hard-set quantity** | `POST /cart/items` and `PATCH /cart/items/:id` **set** the quantity, not increment it. |
| **Price snapshot** | The reseller's price at the time of `POST /cart/items` is stored on the cart item. |
| **Price re-validation** | At checkout the server re-checks all prices. If any have changed, checkout is rejected with a `422` listing the affected products. |
| **Empty cart** | If no active cart exists, `GET /cart` returns a zeroed structure (`id: null`) rather than a 404. |

**Cart state machine**

```
(cart auto-created) → active  →  checked_out
                               ↑ (cleared via DELETE /cart — stays active with 0 items)
```

---

## 4. Cart Endpoints

### 4.1 GET /cart — View cart

Returns the active cart, or a zeroed structure if no cart exists yet.

```http
GET /api/v2/reseller/cart
Authorization: Bearer <token>
```

**Response 200 — cart with items**
```json
{
  "id": 12,
  "status": "active",
  "items_count": 2,
  "subtotal": 42500.0,
  "items": [
    {
      "id": 55,
      "product_id": 3,
      "name": "Teh Botol 250ml",
      "sku": "TB-250",
      "image_url": "/rails/active_storage/blobs/redirect/.../tb250.jpg",
      "quantity": 5,
      "unit_price": 8500.0,
      "line_total": 42500.0
    }
  ]
}
```

**Response 200 — no active cart yet**
```json
{
  "id": null,
  "status": "active",
  "items_count": 0,
  "subtotal": 0.0,
  "items": []
}
```

> When `id` is `null` the cart has not been created yet. Handle this the same way as an empty cart.

---

### 4.2 DELETE /cart — Clear cart

Removes **all items** from the active cart. The cart record stays active (you can keep adding items).

```http
DELETE /api/v2/reseller/cart
Authorization: Bearer <token>
```

**Response 200** — returns the emptied cart:
```json
{
  "id": 12,
  "status": "active",
  "items_count": 0,
  "subtotal": 0.0,
  "items": []
}
```

**Response 200** — if there was no active cart, returns the empty structure:
```json
{
  "id": null,
  "status": "active",
  "items_count": 0,
  "subtotal": 0.0,
  "items": []
}
```

---

### 4.3 POST /cart/items — Add item

Adds a product to the cart, **or hard-sets its quantity** if the product is already in the cart.

```http
POST /api/v2/reseller/cart/items
Authorization: Bearer <token>
Content-Type: application/json

{
  "product_id": 3,
  "quantity": 5
}
```

**Body parameters**

| Field        | Type    | Required | Description                          |
|--------------|---------|----------|--------------------------------------|
| `product_id` | integer | ✅        | ID from `GET /products`              |
| `quantity`   | integer | ✅        | Desired quantity; must be ≥ 1        |

**Response 201** — returns the full cart (same shape as `GET /cart`)

**Response 404**
```json
{ "error": "Not found", "message": "Product not found" }
```

**Response 422 — validation errors**
```json
{ "error": "Validation failed", "message": "Quantity must be greater than 0" }
{ "error": "Validation failed", "message": "Product is not active" }
{ "error": "Validation failed", "message": "Product is not available for your reseller account" }
{ "error": "Validation failed", "message": "No active price found for this product" }
```

> **Upsert behaviour:** If `product_id` 3 is already in your cart with quantity 2 and you  
> call this endpoint with `quantity: 10`, the cart item will show `quantity: 10`, not `12`.

---

### 4.4 PATCH /cart/items/:id — Update quantity

Hard-sets the quantity on an **existing** cart item. Use the `id` field from the `items` array in the cart response.

```http
PATCH /api/v2/reseller/cart/items/55
Authorization: Bearer <token>
Content-Type: application/json

{
  "quantity": 8
}
```

**Body parameters**

| Field      | Type    | Required | Description                   |
|------------|---------|----------|-------------------------------|
| `quantity` | integer | ✅        | New quantity; must be ≥ 1     |

**Response 200** — returns the full updated cart

**Response 404**
```json
{ "error": "Not found", "message": "Cart item not found" }
```

**Response 422**
```json
{ "error": "Validation failed", "message": "Quantity must be greater than 0" }
```

> To **remove** an item, use `DELETE /cart/items/:id`, not `quantity: 0` — sending  
> `quantity: 0` returns a `422`.

---

### 4.5 DELETE /cart/items/:id — Remove item

Removes a single item from the cart.

```http
DELETE /api/v2/reseller/cart/items/55
Authorization: Bearer <token>
```

**Response 200** — returns the full cart without the removed item

**Response 404**
```json
{ "error": "Not found", "message": "Cart item not found" }
```

---

### 4.6 POST /cart/checkout — Checkout

Converts the active cart into a `ProductPurchaseOrder` (draft state). The cart is then marked `checked_out` and a new cart will be created on the next `POST /cart/items`.

```http
POST /api/v2/reseller/cart/checkout
Authorization: Bearer <token>
Content-Type: application/json

{
  "payment_method": "transfer",
  "delivery_method": "courier",
  "pick_time": "2026-03-19T10:00:00+00:00"
}
```

**Body parameters**

| Field             | Type   | Required | Description                                                                      |
|-------------------|--------|----------|----------------------------------------------------------------------------------|
| `payment_method`  | string | ✅        | `transfer` or `cash`                                                             |
| `delivery_method` | string | ✅        | `pickup`, `courier`, or `third_party`                                            |
| `pick_time`       | string | ✅        | ISO8601 datetime. Must be hourly (on the hour), between 04:00-18:00, not in past. For orders after 15:00, must be next day or later. |

**Response 201** — the created purchase order:
```json
{
  "id": 88,
  "status": "draft",
  "payment_method": "transfer",
  "delivery_method": "courier",
  "pick_time": "19 Mar 2026 10:00",
  "total_amount": 42500.0,
  "vendor": {
    "id": 1,
    "name": "HJ Pusat"
  },
  "plan_items": [
    {
      "id": 201,
      "item_id": 3,
      "item_type": "Product",
      "item_name": "Teh Botol 250ml",
      "quantity": 5.0,
      "unit_price": 8500.0,
      "total_price": 42500.0
    }
  ],
  "created_at": "2026-03-01T09:15:00.000Z",
  "updated_at": "2026-03-01T09:15:00.000Z"
}
```

**Response 422 — empty cart**
```json
{ "error": "Validation failed", "message": "Cart is empty" }
```

**Response 422 — missing or invalid pick_time**
```json
{ "error": "Validation failed", "message": "Pick time cannot be in the past" }
{ "error": "Validation failed", "message": "Pick time must be set on the hour" }
{ "error": "Validation failed", "message": "Pick time must be between 04:00 and 18:00" }
{ "error": "Validation failed", "message": "Pick time must be at least next day for orders created after 15:00" }
```

**Response 422 — stale prices**
```json
{
  "error": "Validation failed",
  "message": "Some item prices have changed: Teh Botol 250ml (price changed), Nutrisari 200ml (price no longer available). Please review your cart."
}
```

**Response 422 — invalid method values**
```json
{
  "error": "Validation failed",
  "message": "Invalid payment_method 'credit'. Valid values: transfer, cash"
}
```

> **After a stale price error:** Call `GET /cart` to see current items, then either remove  
> stale products and re-add them (which will snapshot the new price) or show a diff to the  
> user before re-attempting checkout.

---

## 5. Purchase Orders

### GET /product_purchase_orders

Returns a paginated list of the reseller's orders.

```http
GET /api/v2/reseller/product_purchase_orders?page=1
Authorization: Bearer <token>
```

**Response 200**
```json
{
  "data": [
    {
      "id": 88,
      "status": "draft",
      "total_amount": 42500.0,
      "items_count": 1,
      "created_at": "2026-03-01T09:15:00.000Z"
    }
  ],
  "meta": { "current_page": 1, "total_page": 3, "total_data": 14, ... }
}
```

**Order statuses** (in lifecycle order):

| Status      | Meaning                                              |
|-------------|------------------------------------------------------|
| `draft`     | Created by checkout, awaiting reseller confirmation  |
| `published` | Reseller submitted the order to the parent tenant    |
| `approved`  | Parent tenant accepted the order                     |
| `cancelled` | Order was cancelled                                  |
| `sent`      | Goods dispatched by parent tenant                    |
| `completed` | Order fulfilled and closed                           |

---

### GET /product_purchase_orders/:id

Full order detail including all line items.

```http
GET /api/v2/reseller/product_purchase_orders/88
Authorization: Bearer <token>
```

**Response 200** — same shape as the checkout `201` response.

---

### POST /product_purchase_orders/:id/publish

Reseller confirms and submits a `draft` order.

```http
POST /api/v2/reseller/product_purchase_orders/88/publish
Authorization: Bearer <token>
```

---

## 6. Response Shapes

### Cart object

```json
{
  "id": 12,
  "status": "active",
  "items_count": 2,
  "subtotal": 42500.0,
  "items": [
    {
      "id": 55,
      "product_id": 3,
      "name": "Teh Botol 250ml",
      "sku": "TB-250",
      "image_url": "/rails/active_storage/...",
      "quantity": 5,
      "unit_price": 8500.0,
      "line_total": 42500.0
    }
  ]
}
```

| Field         | Type    | Notes                                                         |
|---------------|---------|---------------------------------------------------------------|
| `id`          | integer / null | `null` when no active cart exists yet                |
| `status`      | string  | Always `"active"` for a live cart                             |
| `items_count` | integer | Number of distinct product lines                              |
| `subtotal`    | float   | Sum of all `line_total` values                                |
| `items[].id`  | integer | **Cart item ID** — use this for PATCH/DELETE, not product_id  |

### Purchase Order (Show)

```json
{
  "id": 88,
  "status": "draft",
  "payment_method": "transfer",
  "delivery_method": "courier",
  "total_amount": 42500.0,
  "vendor": { "id": 1, "name": "HJ Pusat" },
  "plan_items": [
    {
      "id": 201,
      "item_id": 3,
      "item_type": "Product",
      "item_name": "Teh Botol 250ml",
      "quantity": 5.0,
      "unit_price": 8500.0,
      "total_price": 42500.0
    }
  ],
  "created_at": "2026-03-01T09:15:00.000Z",
  "updated_at": "2026-03-01T09:15:00.000Z"
}
```

---

## 7. Error Handling

All error responses follow a consistent shape:

```json
{
  "error": "<short category>",
  "message": "<human-readable detail>"
}
```

### HTTP Status Code Summary

| Code | Meaning                  | When it occurs                                                             |
|------|--------------------------|----------------------------------------------------------------------------|
| 200  | OK                       | Successful GET / update / delete                                           |
| 201  | Created                  | Item added to cart; checkout succeeded                                     |
| 401  | Unauthorized             | Missing, expired, or invalid JWT token                                     |
| 404  | Not Found                | Product or cart item ID does not exist                                     |
| 422  | Unprocessable Entity     | Business rule violation (quantity ≤ 0, stale price, invalid enum, etc.)   |
| 500  | Internal Server Error    | Unexpected server error — report to backend team with request details      |

### Handling `401` — token expiry

```
Request → 401
  ↓
POST /refresh with stored refresh_token
  ├── 200 → save new token, retry original request
  └── 401 → refresh token expired → show login screen
```

### Handling `422` — stale prices at checkout

```
POST /cart/checkout → 422 "Some item prices have changed: ..."
  ↓
GET /cart            → show current cart with stored (old) prices
  ↓
For each affected item:
  DELETE /cart/items/:id   (remove old entry)
  POST   /cart/items       (re-add → snapshots new price)
  ↓
POST /cart/checkout  → retry
```

---

## 8. Business Rules & Edge Cases

| Rule | Behaviour |
|------|-----------|
| **Quantity = 0** | `POST /cart/items` and `PATCH /cart/items/:id` with `quantity: 0` return `422`. Use `DELETE /cart/items/:id` to remove an item. |
| **Re-adding same product** | `POST /cart/items` with an already-present product **sets** quantity to the new value (not additive). |
| **Inactive product** | Adding an inactive product returns `422 "Product is not active"`. |
| **Product not in catalogue** | If the product is not in the parent tenant's catalogue, `POST /cart/items` returns `422 "Product is not available for your reseller account"`. |
| **No pricing record** | If there is no active `TenantProductPrice` for the reseller, `POST /cart/items` returns `422 "No active price found for this product"`. |
| **Empty cart checkout** | `POST /cart/checkout` with zero items returns `422 "Cart is empty"`. |
| **Cart auto-creation** | There is no explicit "create cart" endpoint. The cart is created transparently on the first `POST /cart/items`. |
| **Cart lifecycle** | After a successful checkout the old cart is marked `checked_out`. The next `POST /cart/items` starts a fresh cart. |
| **Price snapshot** | `unit_price` on the cart item is locked in at add time. It does **not** auto-update if the admin changes the price. The stale-price check at checkout surfaces any drift. |
| **DELETE /cart vs DELETE /cart/items/:id** | `DELETE /cart` removes **all** items (bulk clear). `DELETE /cart/items/:id` removes **one** item. Both keep the cart in `active` status. |

---

## 9. Recommended Android Flow

### Full shopping flow

```
1. GET  /products (paginated)
        → display product list with reseller_price

2. User taps "Add to Cart" on product P with qty Q
   POST /cart/items { product_id: P, quantity: Q }
        → 201 → update cart badge (items_count)

3. User opens cart screen
   GET  /cart
        → render item list, subtotal

4. User changes quantity of item I to Q2
   PATCH /cart/items/{I} { quantity: Q2 }
        → 200 → refresh cart UI

5. User removes item I
   DELETE /cart/items/{I}
        → 200 → refresh cart UI

6. User taps "Clear Cart"
   DELETE /cart
        → 200 → show empty cart

7. User proceeds to checkout screen
   → show payment_method picker (transfer / cash)
   → show delivery_method picker (pickup / courier / third_party)

8. User confirms
   POST /cart/checkout { payment_method: "transfer", delivery_method: "courier" }
        ├── 201 → navigate to Order Detail screen with returned order
        └── 422 "prices have changed"
                  → notify user, re-add affected items, retry step 8

9. (Optional) User submits order to supplier
   POST /product_purchase_orders/{id}/publish
        → 200 → order status updates to "published"
```

### Token refresh interceptor (OkHttp example pattern)

```kotlin
// In your OkHttp Authenticator or Interceptor:
if (response.code == 401) {
    val refreshResponse = refreshTokenApi.refresh(storedRefreshToken)
    if (refreshResponse.isSuccessful) {
        saveToken(refreshResponse.body!!.token)
        return request.newBuilder()
            .header("Authorization", "Bearer ${refreshResponse.body!!.token}")
            .build()
            .let { client.newCall(it).execute() }
    } else {
        // Refresh failed — force logout
        navigateToLogin()
    }
}
```

### Cart state model (suggestion)

```kotlin
data class Cart(
    val id: Int?,            // null = no active cart yet
    val status: String,
    val itemsCount: Int,
    val subtotal: Double,
    val items: List<CartItem>
)

data class CartItem(
    val id: Int,             // cart item ID — use for PATCH/DELETE
    val productId: Int,
    val name: String,
    val sku: String,
    val imageUrl: String?,
    val quantity: Int,
    val unitPrice: Double,
    val lineTotal: Double
)
```

---

*Last updated: 2026-03-01 — reflects API v2 Reseller (Cart & Checkout feature)*
