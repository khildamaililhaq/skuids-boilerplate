# Sistem Skuids Core FASE 1: Fitur & Dokumentasi KPI

Dokumen ini menjelaskan secara **mendetail** spesifikasi fungsional sistem Skuids Core. Dokumen ini disusun mengikuti struktur menu aplikasi untuk memudahkan navigasi antara dokumen teknis dan antarmuka pengguna sebetulnya.

Fitur dikelompokkan menjadi tiga bagian utama:
1.  **Core Dashboard**: Kendali Pusat (Principal).
2.  **Tenant Dashboard**: Operasional Mitra (Distributor/Agen).
3.  **Mobile API**: Aplikasi lapangan untuk Salesman & Kurir.

---

## 1. Core Dashboard (System Admin)
**Akses**: Khusus Administrator Pusat (Principal).
**Cakupan**: Manajemen platform global, hierarki kemitraan, dan standarisasi master data.

### **1.1. Manajemen Tenant & Wilayah (Modul Organisasi)**
**Menu**: `Organisasi` -> `Tenant` (Mitra), `Wilayah` (Area), `Gerai` (Outlet).

#### **A. Manajemen Tenant (Mitra Usaha)**
*   **Definisi**: Entitas bisnis yang bekerjasama dengan Skuids Core.
*   **Struktur Level (Hierarki Kemitraan)**:
    Sistem menerapkan validasi ketat (`TenantLevelValidator`) untuk menjaga rantai distribusi:
    1.  **HJ Own (Pusat)**:
        *   Pemilik brand & sistem.
        *   Hanya bisa memiliki anak usaha: `Licensed` atau `Distributor`.
    2.  **Licensed (Lisensi)**:
        *   Mitra strategis skala besar.
        *   Bisa memiliki anak usaha: `Distributor`.
    3.  **Distributor**:
        *   Ujung tombak distribusi ke toko retail.
        *   **Tidak bisa** memiliki anak usaha (Level terbawah).
    4.  **Franchise**: Model khusus untuk gerai mandiri.

*   **Penting**: Hubungan Induk-Anak ini menentukan **Alur Pembelian Stok**. Distributor hanya bisa membeli barang dari Induknya (Parent Tenant).

*   **Komponen Pembentuk Tenant**:
    Saat sebuah Tenant dibuat, sistem menyiapkan "Wadah Operasional" yang berisi:
    1.  **Area Operasional**: Zonasi wilayah kerja (misal: Kec. Sukolilo).
    2.  **StockPoint (Gudang)**: Lokasi fisik penyimpanan barang.
    3.  **User Backoffice**: Tim admin yang bekerja di depan PC.
    4.  **User Lapangan (Mobile)**: Tim Sales & Driver yang bekerja via Apps.
    5.  **Produk & Harga**: Daftar barang yang diizinkan dijual beserta "Harga Modal" dari Pusat.

*   **KPI (Indikator Kinerja)**:
    *   **Onboarding Time**: Target < 10 menit untuk setup Mitra baru hingga siap jualan.
    *   **Hierarchy Compliance**: 0% pelanggaran struktur (misal: Distributor membawahi Distributor lain).

#### **B. Manajemen Area & Gudang Otomatis**
*   **Masalah**: Seringkali admin lupa membuat Gudang setelah membuat Wilayah, menyebabkan error saat stok opname.
*   **Solusi Sistem**:
    *   Fitur **Auto-Create StockPoint**: Setiap kali Admin membuat `Area` baru, sistem secara otomatis (via background job) membuatkan satu `StockPoint` (Gudang) default yang terhubung ke area tersebut.
    *   Gudang ini langsung diberi label "Default" dan siap menerima barang.

### **1.2. Data Master (Katalog Produk)**
**Menu**: `Varian`, `Produk`, `Bahan Baku`, `Kemasan`.

#### **A. Hierarki Produk & Bill of Materials (Resep)**
Sistem membedakan barang menjadi 3 jenis untuk menghitung HPP (Harga Pokok Penjualan) secara presisi:

1.  **Raw Material (Bahan Mentah)**:
    *   Barang dasar yang dibeli dari Supplier Luar.
    *   Contoh: *Gula Pasir (Karung), Bubuk Kopi (Kiloan), Botol Kosong*.
    *   Tidak dijual langsung ke konsumen.
2.  **Material (Bahan Setengah Jadi / Operasional)**:
    *   Hasil olahan internal atau barang pendukung.
    *   Contoh: *Simple Syrup* (Hasil masak Gula + Air).
    *   Memiliki **Resep (BOM)**: 1 Liter Sirup = 0.8kg Gula + 0.5 Liter Air.
3.  **Product (Bahan Jadi / SKU Jual)**:
    *   Barang final yang dijual ke Toko/Outlet.
    *   Contoh: *Kopi Susu Gula Aren (Botol 250ml)*.
    *   **Resep (BOM)**: 1 Botol = 30ml Sirup + 5gr Kopi + 1 Botol Kosong.

*   **Dampak Sistem**: Saat Produksi dijalankan, stok akan terpotong secara berantai (Chain Reaction) dari Product -> Material -> Raw Material.

#### **B. Logika Harga Bertingkat (Layered Pricing)**
Sistem menjaga margin keuntungan di setiap level dengan dua jenis harga:

1.  **Base Price (Harga Modal/HPP)**:
    *   Harga acuan saat Mitra membeli barang dari Pusat.
2.  **Floor Price (Harga Batas Bawah)**:
    *   Harga jual **minimum** yang diizinkan di pasar.
    *   Sistem akan **memblokir** transaksi jika Salesman mencoba menjual di bawah harga ini (Anti-Predatory Pricing).

### **1.3. Pengadaan & Produksi Global**
*   **Fungsi**: Dashboard Core hanya bersifat **Monitoring**. Pusat dapat melihat:
    *   Total stok bahan baku di seluruh Indonesia.
    *   Efisiensi produksi (Yield Rate) tiap Mitra.
    *   Namun, Pusat **tidak boleh** mengintervensi/mengedit data stok Mitra secara langsung (Otonomi Mitra).

---

## 2. Tenant Dashboard (Dashboard Mitra)
**Akses**: Admin Distributor / Agen / Licensee.
**Cakupan**: Menjalankan bisnis, Mengelola Salesman, Stok, dan Keuangan.

### **2.1. Penjualan (Sales & Distribution)**
**Menu**: `Gerai`, `Pesanan`, `Pengiriman` (Delivery Orders).

#### **A. Manajemen Gerai (Konsep "Digital Twin")**
Sistem menciptakan "Kembaran Digital" untuk setiap toko fisik di dunia nyata.

*   **Fitur Anti-Fraud (Verifikasi Lokasi)**:
    1.  **Geo-Tagging**: Saat toko didaftarkan, Salesman wajib menyalakan GPS.
    2.  **Approval Lock**: Begitu Admin klik `Approve`, koordinat GPS toko **dikunci mati**. Tidak bisa digeser-geser lagi.
    3.  **QR Code Identity**:
        *   Sistem mencetak QR Code unik (PDF).
        *   Stiker QR ini ditempel di fisik toko.
        *   **Aturan Kunjungan**: Salesman **WAJIB SCAN QR** fisik ini. Jika hanya mengandalkan GPS (yang bisa dipalsukan dengan FakeGPS Apps), sistem akan menolak. Kombinasi GPS + QR Fisik menjamin kehadiran 99.9%.

#### **B. Delivery Order (Siklus Kunjungan Sales)**
Menu ini mengatur perpindahan stok dari "Gudang" ke "Mobil Sales" lalu ke "Toko".

*   **Siklus Hidup Transaksi**:
    1.  **Draft (Perencanaan)**: Admin menyiapkan list toko yang akan dikunjungi besok.
    2.  **Published (Loading Barang)**:
        *   Barang keluar dari Gudang Utama -> Masuk ke "Stok Keliling" (Kanvas).
        *   Harga dikunci pada detik ini (jika besok harga naik, order ini tetap pakai harga lama).
    3.  **Active (Transaksi Lapangan)**:
        *   Salesman input barang laku.
        *   Salesman input barang retur (basi/rusak).
    4.  **Closed (Rekonsiliasi)**:
        *   Salesman kembali ke kantor.
        *   Sistem menghitung **Rumus Konsumsi**:
            `Terjual` = `Stok Awal di Mobil` - `Sisa Barang dibawa Pulang` - `Retur`.
        *   Otomatis menerbitkan Invoice Tagihan.

*   **Penting**: Sistem ini menggunakan logika **Sales Canvas/Van Selling**. Salesman membawa stok mobile, bukan sekadar mencatat order (Taking Order).

### **2.2. Produksi (Dapur/Pabrik Mitra)**
**Menu**: `Perintah Produksi`.

*   **Dual Mode Produksi**:
    1.  **Produksi Material**: Masak bahan pendukung (misal: Masak Gula).
        *   Input: Gula Pasir (Raw). Output: Sirup (Material).
    2.  **Produksi Produk**: Pembotolan/Packaging.
        *   Input: Sirup (Material) + Botol. Output: Kopi Botolan (Product).

*   **Kontrol Kualitas**:
    *   Admin wajib input `Quantity Reject` (Gagal).
    *   Jika Reject terlalu tinggi, sistem akan memberi notifikasi indikasi kebocoran/ketidakbecusan produksi.

### **2.3. Gudang & Mutasi Stok (Inventory)**
**Menu**: `Stok Point`, `Pindah Stok`.

#### **A. Konsep Ledger (Buku Besar)**
Stok di Skuids Core **haram** dimanipulasi manual (No "Edit Stock"). Semua perubahan wajib melalui transaksi:
*   Jika stok fisik > sistem? Buat transaksi **Opname Surplus**.
*   Jika stok fisik < sistem? Buat transaksi **Opname Loss** (Barang Hilang).
*   *Mengapa?* Agar setiap butir barang yang hilang ada jejak "Siapa, Kapan, dan Kenapa".

#### **B. Pindah Stok (Internal Transfer)**
Digunakan untuk memindahkan barang antar gudang dalam satu perusahaan (misal: Gudang Pusat -> Gudang Cabang).
*   **Fitur "In-Transit"**:
    *   Saat barang keluar dari Gudang A, stok di Gudang A langsung berkurang.
    *   Namun, stok di Gudang B **belum bertambah**.
    *   Stok mrnggantung di status "In-Transit". Ini mencegah stok ganda (double counting) saat opname dilakukan ketika truk sedang berjalan.

### **2.4. Keuangan (Finance)**
**Menu**: `Tagihan Pelanggan`, `Tagihan Supplier`, `Setor Tunai`.

#### **A. Arsitektur Invoice Terpadu**
Satu tabel `Invoices` menangani dua sisi:
*   **Piutang (AR)**: Uang yang harus kita tagih ke Toko/Outlet.
*   **Hutang (AP)**: Uang yang harus kita bayar ke Pusat/Supplier.

#### **B. Manajemen Setoran Tunai (Cash Handover)**
Fitur krusial untuk mencegah penggelapan uang oleh Salesman.
*   **Masalah**: Salesman bawa uang tunai jutaan rupiah setiap hari.
*   **Solusi Sistem**:
    1.  Di aplikasi, Salesman mencatat "Terima Uang Rp 1 Juta". -> Sistem mencatat **Hutang Salesman ke Kantor = 1 Juta**.
    2.  Sore hari, Admin menerima uang fisik.
    3.  Admin Klik "Terima Setoran". -> Sistem menghapus Hutang Salesman.
    4.  **Shortage (Kurang Setor)**:
        *   Jika Salesman lapor terima 1 Juta, tapi fisik cuma setor 900rb?
        *   Sistem otomatis mencatat 100rb sebagai "Potongan Gaji / Kasbon" atas nama Salesman tersebut.

---

## 3. Mobile API (Aplikasi Lapangan)
**Pengguna**: Salesman (Motoris/Kanvas) & Driver.

#### **A. Sesi & Keamanan Data (Offline First)**
*   **JWT Auth**: Login sekali, aman selamanya (selama aktif). Token diperbarui otomatis setiap jam tanpa mengganggu user.
*   **Offline Capability**: Salesman tetap bisa jualan di area susah sinyal. Data akan disinkronisasi ("Sync") begitu dapat sinyal internet.

#### **B. Operasional Kunjungan (The Visit Loop)**
Flow kerja Salesman diatur ketat langkah demi langkah:

1.  **Check-In (Validasi)**:
    *   Salesman sampai di toko.
    *   Buka menu kamera di Apps -> Scan QR Toko.
    *   Sistem memvalidasi jarak GPS < 100 meter.
    *   *Result*: "Check-In Berhasil". Timer durasi kunjungan dimulai.

2.  **Transaksi (Selling)**:
    *   **Stock Check**: Input sisa stok kompetitor (opsional) dan stok sendiri di rak.
    *   **Selling**: Menurunkan barang dari motor/mobil.
    *   **Promotion**: Memberikan barang bonus/promo (jika ada program).
    *   **Return**: Mengambil barang rusak.

3.  **Check-Out (Payment)**:
    *   Toko membayar (Tunai/Transfer).
    *   Salesman foto bukti bayar.
    *   Klik "Selesai Kunjungan".
    *   Sistem mengunci transaksi, mengurangi stok mobil, dan mencetak struk bluetooth (opsional).

#### **C. Akuisisi Outlet Baru**
Untuk Tim Sales Hunter, aplikasi memiliki menu khusus `Register Outlet`.
*   Data wajib: Foto Depan Toko & KTP Pemilik.
*   Status awal adalah **Draft**. Salesman belum bisa jualan ke toko ini sampai Admin kantor melakukan Verifikasi & Approval (mencegah toko fiktif).

---
*Dokumen ini diperbarui terakhir pada: Februari 2026.*
