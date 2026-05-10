# Sales Workflow & Location Locking: Phased Implementation Plan

This document outlines the phased implementation of the new sales team workflow, incorporating QR code-based location locking, stock management for sales carry, and a full order-to-payment cycle for outlets.

## Core Concepts

-   **Location Locking**: Sales team members (SM/SD) must physically be at a location (`StockPoint` or `Outlet`) to perform critical actions. This is enforced by scanning a location-specific QR code and verifying the user's GPS coordinates.
-   **Unlock Token**: A successful scan provides a short-lived authorization token (`unlock_token`) required for subsequent API calls at that location.
-   **Sales Carry**: Stock held by a Sales Delivery (SD) and Sales Maintain person is tracked as their inventory, separate from `StockPoint` inventory.
-   **FIFO Compliance**: All stock movements will respect the First-In, First-Out principle, managed by existing stock services.
-   **Unified Order Flow**: All product placements at an outlet, whether by an SM or SD, will generate a consistent set of records: `OutletOrder`, `Delivery`, and `Invoice`.
-   **PDF Generation**: Invoices and QR Code labels must be printable to PDF format, including the company logo for branding.

---

## Phase 0: PDF Generation Setup

**Goal**: Install and configure a PDF generation library to be used for creating printable invoices and QR code labels.

### 0.1. Gem Installation
-   Add the `wicked_pdf` gem to the `Gemfile`. This gem acts as a wrapper for the `wkhtmltopdf` command-line tool.
-   Add the `wkhtmltopdf-binary` gem to provide the necessary binary for `wicked_pdf`.
-   Run `bundle install`.

### 0.2. Configuration
-   Generate the initializer file for `wicked_pdf` by running `rails generate wicked_pdf`.
-   Configure the `wicked_pdf.rb` initializer to set the path to the `wkhtmltopdf` binary.

### 0.3. Basic Implementation
-   Create a generic layout for PDF documents in `app/views/layouts/pdf.html.erb`. This will handle basic HTML structure.
-   Add a `respond_to` block in `ApplicationController` to handle `.pdf` requests globally, allowing any controller to render a PDF view.

---

## Phase 1: Foundational QR & Location Locking

**Goal**: Establish the core QR code generation and location validation mechanism. This phase focuses on the security and authorization foundation.

### 1.1. Database & Model Changes

-   **Migrations**:
    -   Add `qr_code_token:string` to `outlets` and `stock_points` tables with a unique index.
    -   Add `location_locked:boolean` (default: `false`) to `outlets` and `stock_points`.

-   **Models (`Outlet`, `StockPoint`)**:
    -   Add `before_create` callback to generate a unique `qr_code_token`.
    -   The `location_locked` flag on an `Outlet` will be set to `true` when its status is changed from `Draft`.

### 1.2. QR Code Generation

-   **Service (`QrCodeService`)**:
    -   A new service responsible for:
        -   Taking a location object (`Outlet` or `StockPoint`) as input.
        -   Generating an SVG of the QR code containing the `qr_code_token`.
    -   Uses the `rqrcode` gem.

-   **Tenant View Integration**:
    -   In the `Core::Tenants::OutletsController` and `Core::Tenants::StockPointsController`, add an action/view to display the QR code for a specific location, allowing tenant staff to print it as a sticker. This view will be renderable as a PDF and include the tenant's logo.

### 1.3. API Endpoint for Validation

-   **Route**: `POST /api/v1/locations/validate_scan`
-   **Controller**: `Api::V1::LocationsController`
-   **Request Body**:
    ```json
    {
      "qr_code_token": "secure_token_from_qr",
      "latitude": 1.2345,
      "longitude": 103.5678
    }
    ```
-   **Logic (`Locations::ValidationService`)**:
    1.  Find `Outlet` or `StockPoint` by `qr_code_token`.
    2.  If not found, return `404 Not Found`.
    3.  If the location's `location_locked` is `false`, validation is not required; return success.
    4.  Calculate the distance between the request's coordinates and the location's stored `lat`/`long`.
    5.  If distance is within a tolerance (e.g., 50 meters), generate a short-lived JWT `unlock_token`. This token should contain the `user_id` and the `location_id`/`location_type`.
-   **Responses**:
    -   **200 OK (Success)**:
        ```json
        {
          "message": "Location validated successfully.",
          "unlock_token": "short_lived_jwt_token",
          "location": {
            "id": 123,
            "type": "Outlet",
            "name": "Outlet A"
          }
        }
        ```
    -   **422 Unprocessable Entity (Failure)**: `{ "error": "Distance too far from location." }`
    -   **404 Not Found (Failure)**: `{ "error": "Invalid QR Code." }`

---

## Phase 2: Outlet Approval & SM Workflow

**Goal**: Implement the Sales Maintainer's role in verifying new outlets and performing ad-hoc stocking.

### 2.1. Model & Service Changes

-   **Migration**: Add `troublesome:boolean` (default: `false`) and `credit_score:integer` (default: `100`) to the `outlets` table. Add `approved_by_id`, `rejected_at`, `rejection_reason` fields for approval tracking.
-   **Service (`Outlets::ApproveService`)**:
    -   Takes `outlet`, `user` (SM), and optional `rejection_reason` as input.
    -   Approves outlet: Changes status to `Approved`, sets `location_locked = true`, sets `approved_by_id`.
    -   Rejects outlet: Changes status to `Draft`, records `rejected_at` and `rejection_reason`, requires reason.
-   **Service (`Outlets::MarkTroublesomeService`)**:
    -   Marks outlet as `troublesome = true`.
    -   Reduces `credit_score` by 10 (minimum 0) for credit limits and future payment restrictions.

### 2.2. API Endpoints for SM

-   **Route**: `POST /api/v1/outlets/:outlet_id/approve`
    -   **Authorization**: Requires `unlock_token` header.
    -   **Request Body**: Empty (just triggers approval)
    -   **Logic**: Calls `Outlets::ApproveService` to approve outlet.
    -   **Response**: `{ "message": "Outlet approved successfully", "outlet": {...} }`

-   **Route**: `POST /api/v1/outlets/:outlet_id/reject`
    -   **Authorization**: Requires `unlock_token` header.
    -   **Request Body**: `{ "rejection_reason": "Reason for rejection" }`
    -   **Logic**: Calls `Outlets::ApproveService` to reject outlet.
    -   **Response**: `{ "message": "Outlet rejected", "outlet": {...} }`

-   **Route**: `POST /api/v1/outlets/:outlet_id/mark_troublesome`
    -   **Authorization**: Requires `unlock_token` header.
    -   **Request Body**: `{ "troublesome": true, "reason": "Optional reason" }`
    -   **Logic**: Calls `Outlets::MarkTroublesomeService` to flag outlet.
    -   **Response**: `{ "message": "Outlet marked", "outlet": {...} }`

-   **Route**: `POST /api/v1/outlets/:id/place_stock`
    -   **Authorization**: Requires `unlock_token`.
    -   **Request Body**: `{ "items": [{ "product_id": ..., "quantity": ... }] }`
    -   **Logic**: A new service (`Sales::SpotSaleService`) will:
        1.  Create an `OutletOrder`.
        2.  Create a `Delivery` record associated with the order.
        3.  Create an `Invoice`.
        4.  Use the `Stocks::TransferService` (from Phase 3) to move stock from the SM's sales carry to the outlet (as a receivable).

### 2.3. Assignment Tracking for KPI

**Goal**: Track all visits and tasks assigned to sales team members to measure KPIs (visits completed, outlets approved, stock delivered, etc.).

-   **Migration**: Create `assignments` table:
    -   `id:bigint` (primary key)
    -   `user_id:bigint` (FK to User) - The sales team member assigned
    -   `outlet_id:bigint` (FK to Outlet) - The outlet being visited
    -   `area_id:bigint` (FK to Area) - The area (denormalized for reporting)
    -   `tenant_id:bigint` (FK to Tenant) - For multi-tenant filtering
    -   `assignment_type:string` (enum: `acquisition`, `maintenance`, `delivery`) - Type of visit
    -   `task_type:string` (enum: `visit_plan`, `ad_hoc_visit`) - Planned vs ad-hoc
    -   `status:string` (enum: `pending`, `in_progress`, `completed`, `cancelled`) - Status
    -   `scheduled_date:date` - When assignment was scheduled
    -   `visited_at:datetime` - When actually visited (QR scan)
    -   `completed_at:datetime` - When marked complete
    -   `notes:text` - Notes from the visit
    -   `lat:decimal`, `long:decimal` - GPS coordinates of visit
    -   Indexes: `[user_id, status]`, `[outlet_id, visited_at]`, `[tenant_id, visited_at]`

-   **Model (`Assignment`)**:
    -   `belongs_to :user`, `belongs_to :outlet`, `belongs_to :area`, `belongs_to :tenant`
    -   Validations: `user`, `outlet`, `assignment_type`, `task_type` required
    -   Scopes: `pending`, `completed`, `for_user`, `for_area`, `by_date_range`

-   **Service (`Assignments::CreateFromVisitService`)**:
    -   When a location is validated via QR code scan (unlock_token generated), automatically creates/updates an assignment.
    -   Updates `visited_at` and sets `status` to `in_progress`.
    -   Parameters: `user_id`, `outlet_id`, `lat`, `long`, `assignment_type`

-   **Service (`Assignments::CompleteService`)**:
    -   Completes an assignment after work is done (approve outlet, place stock, etc.).
    -   Sets `status` to `completed` and `completed_at` timestamp.

-   **API Endpoint**: `GET /api/v1/assignments`
    -   Query filters: `status`, `user_id`, `outlet_id`, `from_date`, `to_date`, `assignment_type`
    -   Returns assignments for reporting and KPI tracking.

-   **API Endpoint**: `GET /api/v1/assignments/:id`
    -   Returns detailed assignment with visit metadata.

### 2.4. Notification System

-   **Migration**: Create `notifications` table (`user_id`, `notifiable_type`, `notifiable_id`, `message`, `read_at:datetime`).
-   **Service (`Outlets::NotifySalesMaintenanceService`)**:
    -   Triggered via an `after_create` callback on the `Outlet` model.
    -   Finds the SM(s) whose `SalesMaintainArea` covers the new outlet's area.
    -   Creates a `Notification` record for each relevant SM.
-   **API Endpoint**: `GET /api/v1/notifications`
    -   Returns a list of unread notifications for the `current_user`.

---

## Phase 3: Sales Delivery & Stock Management

**Goal**: Enable Sales Delivery personnel to manage their inventory and make deliveries.

### 3.1. Stock Model Refactoring

-   **Migration**:
    -   Add `location_type:string` and `location_id:bigint` to the `stocks` table.
    -   Create a polymorphic index on `[:location_type, :location_id]`.
-   **Model (`Stock`)**:
    -   Define `belongs_to :location, polymorphic: true`. This allows a stock record to belong to a `StockPoint` or a `User` (for sales carry).

### 3.2. Core Stock Transfer Service

-   **Service (`Stocks::TransferService`)**:
    -   **Inputs**: `item`, `quantity`, `from_location`, `to_location`, `tenant`.
    -   **Logic**:
        1.  Wrap in a database transaction.
        2.  Call `Stocks::ProductStockOutService` to perform a FIFO-compliant withdrawal from the `from_location`. This service already handles batch/expiry details.
        3.  Call `Stocks::ProductStockInService` to add the stock to the `to_location`, ensuring the `batch_number` and `expired_date` are preserved from the source stock.
        4.  Create `StockMovement` records for both sides of the transfer.

### 3.3. API for Stock Loading (Self-Serve)

-   **Route**: `POST /api/v1/stock_transfers/load_carry`
-   **Authorization**: Requires `unlock_token` for the source `StockPoint`.
-   **Request Body**:
    ```json
    {
      "stock_point_id": 1,
      "items": [
        { "product_id": 101, "quantity": 50 },
        { "product_id": 102, "quantity": 30 }
      ]
    }
    ```
-   **Logic**: Iterates through items and calls `Stocks::TransferService` for each, moving stock from the specified `StockPoint` to the `current_user`.

---

## Phase 4: Order, Delivery, and Payment Cycle

**Goal**: Implement the full order-to-cash cycle for outlets.

### 4.1. New Data Models

-   **`OutletOrder < Order`**: An STI model for sales to outlets.
-   **`Delivery`**: `belongs_to :outlet_order`, `belongs_to :user` (the SD). Tracks `delivered_at`, and contains `delivery_items` (a `has_many` association detailing products and quantities delivered).
-   **`Payment`**: `belongs_to :invoice`, `belongs_to :user` (who collected). Tracks `amount`, `payment_date`, `payment_method`.

### 4.2. Invoice Model Extension

-   **Migration**: Add `paid_amount:decimal` and `balance:decimal` to `invoices`. Add `status:string` and update the enum to include `partially_paid`.
-   **Callbacks**: An `after_create` on the `Payment` model will update the associated `Invoice`'s `paid_amount`, `balance`, and `status`.

### 4.3. API Endpoints for SD

-   **Route**: `GET /api/v1/delivery_schedule`
    -   **Logic**: Returns a list of `Outlets` assigned to the `current_user`'s area, grouped by `order_day`.

-   **Route**: `POST /api/v1/deliveries`
    -   **Authorization**: Requires `unlock_token` for the `Outlet`.
    -   **Request Body**:
        ```json
        {
          "outlet_id": 123,
          "outlet_order_id": 456, // Optional, if delivery is for a planned order
          "items": [
            { "product_id": 101, "quantity": 10 }
          ]
        }
        ```
    -   **Logic (`Deliveries::CreateService`)**:
        1.  Creates a `Delivery` record.
        2.  Uses `Stocks::TransferService` to move stock from the SD's sales carry to the outlet (conceptually, this is now a receivable).

-   **Route**: `POST /api/v1/payments`
    -   **Request Body**:
        ```json
        {
          "invoice_id": 789,
          "amount": 50.00,
          "payment_method": "cash"
        }
        ```
    -   **Logic (`Payments::CreateService`)**: Creates a `Payment` record, which in turn updates the `Invoice`.

---

## Phase 5: Tenant View Integration

**Goal**: Provide visibility and management tools for tenant staff.

-   **CRUD Interfaces**: Build standard `Crud::Configurable` interfaces for `OutletOrders`, `Deliveries`, and `Payments`.
-   **Invoice Printing**: Add a "Print to PDF" button on the `Invoice` show page in the Tenant view. This will render the invoice details in a clean, printable format.
-   **Receivables Dashboard**: A new dashboard page in the Tenant view showing a summary of invoices with `pending` or `partially_paid` statuses, including aging reports (e.g., 0-30, 31-60, 60+ days overdue).
-   **QR Code Management**: Add a "Print QR Code" button to the `show` pages for `Outlets` and `StockPoints`.

---

## Phase 6: Automation & Refinements

**Goal**: Automate routine tasks and finalize documentation.

-   **Automated Stock Disposal**:
    -   **Sidekiq Cron Job**: A daily job (`ExpiredStockDisposalJob`).
    -   **Logic**: Finds `Stock` records where `value` is 0 and `expired_date` has passed. Calls `Stocks::DisposeExpiredStockService` for each. Sends a summary email to tenant administrators.
-   **API Documentation**:
    -   Create comprehensive request specs (`spec/requests/api/v1/...`) for all new endpoints.
    -   Use `rswag` to define schemas, parameters, and responses.
    -   Run `rake rswag:specs:swaggerize` to generate the final `swagger.yaml` file.
