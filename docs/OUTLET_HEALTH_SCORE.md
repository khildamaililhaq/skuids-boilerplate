# Outlet Health Score

## Ringkasan

Fitur ini menghitung `Kesehatan Outlet` berbasis transaksi konsinyasi. Perhitungan ditrigger **event-driven saat Delivery Order ditutup (`close`)**, bukan job rutin.

Alasan: data final baru lengkap saat close (drop, sold, waste, invoice).

## KPI yang digunakan

1. **Item Rusak** (`SpoiledItem + ExpiredItem + LeakedItem`) — bobot 40 poin
2. **Jumlah Produk Terjual** (`SoldItem` berbayar) — bobot 30 poin
3. **Outstanding Utang** (invoice unpaid/partial/pending) — bobot 30 poin

> Catatan: `order_plan vs aktual drop` adalah KPI `SalesDelivery`, bukan parameter kesehatan outlet.

## Formula Skor

Periode analisis: **90 hari**.

### 1) Waste Score (40)

- `drop_qty = Σ DropItem.quantity`
- `waste_qty = Σ SpoiledItem + ExpiredItem + LeakedItem`
- `waste_ratio = waste_qty / drop_qty`
- `BREAK_EVEN_WASTE_RATIO = 0.175` (hardcoded, margin midpoint 15–20%)

Rumus:

- jika `drop_qty = 0` ⇒ `40`
- jika `waste_ratio >= 0.175` ⇒ `0`
- selain itu ⇒ `40 * (1 - waste_ratio/0.175)^2`

### 2) Sales Score (30)

- `sold_qty = Σ SoldItem.quantity` dengan `unit_price > 0`
- `sell_through = sold_qty / drop_qty`

Rumus:

- jika `drop_qty = 0` ⇒ `15`
- jika `sell_through >= 0.85` ⇒ `30`
- jika `0.60 <= sell_through < 0.85` ⇒ linear interpolation
- jika `< 0.60` ⇒ penalty curve

### 3) Debt Score (30)

- `outstanding_debt = Σ (total_amount - amount_paid)` untuk invoice status `pending/unpaid/partial`
- `total_billed_90d = Σ total_amount` invoice 90 hari terakhir (exclude cancelled)

Rumus:

- jika `total_billed_90d = 0 && outstanding_debt = 0` ⇒ `30`
- jika `total_billed_90d = 0 && outstanding_debt > 0` ⇒ `0`
- selain itu ⇒ `30 * (1 - outstanding_debt/total_billed_90d)^2`

### Total & Grade

- `total = waste_score + sales_score + debt_score` (0..100)
- Grade:
  - A: 80–100
  - B: 65–79
  - C: 50–64
  - D: 35–49
  - E: 0–34

## Kolom Baru Outlet

- `health_score` (integer)
- `health_grade` (char)
- `waste_ratio` (decimal)
- `sell_through_rate` (decimal)
- `last_health_calculated_at` (datetime)
- `consecutive_e_grade_count` (integer)

## Trigger

### Trigger utama

- Setelah `DeliveryOrders::CloseService` sukses (`status -> closed` + invoice dibuat), sistem enqueue:
  - `Outlets::RecalculateHealthScoreJob`

### Trigger tambahan

- Saat outlet ditandai `troublesome`, sistem enqueue recalculation juga.

## Alert Otomatis

Setelah skor dihitung, sistem evaluasi alert:

1. **Debt Collection Alert**
   - kondisi: `debt_score < 10`
   - aksi: auto-create `debt_collection assignment` (`Assignments::CreateDebtCollectionJob`)
   - notifikasi ke Sales Maintain area outlet

2. **Retention Check Alert**
   - kondisi: `waste_score < 20` atau `sales_score < 10`
   - aksi: auto-create retention assignment (`Assignments::CreateRetentionJob`)
   - notifikasi ke Sales Maintain area outlet

3. **Close Recommendation Alert**
   - kondisi: `consecutive_e_grade_count >= 2`
   - aksi: notifikasi rekomendasi tutup outlet ke tenant admin (`Admin`/`SuperAdmin`)

## Outlet Close

Penutupan outlet dilakukan di domain Sales Maintain / Sales General dan Tenant View:

- Service: `Outlets::CloseService`
- API endpoint: `POST /api/v1/outlets/:outlet_id/close`
- Tenant View: `POST /tenant/outlets/:id/close`

Flow `CloseService`:

1. Validasi permission
2. Block jika masih ada Delivery Order aktif
3. Cancel assignment aktif (`pending/in_progress`)
4. Jika masih ada `remaining_debt`, auto-create debt collection assignment
5. Set outlet `status = Closed` dan `is_active = false`
6. Kirim notifikasi ke Sales Maintain area & tenant admin

## Catatan Teknis Penting

- `remaining_debt` sekarang di-refresh saat invoice DO dibuat (menghindari desync cache).
- Konstanta margin (`0.175`) masih hardcoded sesuai keputusan saat ini, dapat dipindah ke settings tenant di fase berikutnya.