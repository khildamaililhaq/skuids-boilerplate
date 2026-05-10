# QR Code Print Implementation - Outlets & Stock Points

## Overview
QR code printing functionality has been implemented for outlets and stock points. This allows tenant users to print QR code stickers for location-based operations.

## Files Created/Modified

### New Files Created:
1. **app/helpers/qr_code_helper.rb** - QR code generation and data helper
2. **app/views/tenant/outlets/print_qr.html.erb** - Outlet QR code print view
3. **app/views/tenant/stock_points/print_qr.html.erb** - Stock point QR code print view
4. **app/views/layouts/print.html.erb** - Print layout with CSS for printing

### Modified Files:
1. **app/controllers/tenant/outlets_controller.rb** - Added print_qr action
2. **app/controllers/tenant/stock_points_controller.rb** - Added print_qr action
3. **app/views/tenant/outlets/show.html.erb** - Added "Print QR Code" button
4. **app/views/tenant/areas/show.html.erb** - Added QR code actions for stock points list
5. **app/helpers/application_helper.rb** - Included QrCodeHelper module
6. **config/routes.rb** - Added print_qr routes for outlets and stock points

## Features

### 1. QR Code Helper (app/helpers/qr_code_helper.rb)
- `qr_code_svg(text, size)` - Generates SVG QR code
- `outlet_qr_code_data(outlet)` - Creates QR code data for outlet location validation
- `stock_point_qr_code_data(stock_point)` - Creates QR code data for stock point location validation

QR codes encode API URLs with `qr_code_token` that can be scanned by mobile app for location validation.

### 2. Print Views
Both outlets and stock points have print views that display:
- Location name (outlet or stock point)
- QR code (SVG format)
- QR token (for reference)
- Additional metadata (address, area, coordinates)

Print views support:
- **HTML Print**: Click "Print" button in browser (Ctrl+P)
- **PDF Download**: Click "PDF" button to download as PDF file
- **Print Styling**: CSS optimized for print layout

### 3. Routes
```ruby
# Outlets
GET /tenant/outlets/:id/print_qr(.:format)   → tenant/outlets#print_qr

# Stock Points
GET /tenant/stock_points/:id/print_qr(.:format) → tenant/stock_points#print_qr
```

### 4. Controller Actions
Both controllers have `print_qr` action that:
- Renders HTML view with print button
- Supports PDF format via `wicked_pdf` gem
- Uses print layout for clean output

### 5. UI Integration
- **Outlet Show Page**: "Print QR Code" button in action buttons
- **Area Show Page**: QR button in stock points table for quick access

## Usage

### For Outlets:
1. Navigate to outlet show page
2. Click "Print QR Code" button
3. Choose: Print directly or Download as PDF
4. Print the page on A4 sticker paper

### For Stock Points:
1. Navigate to area show page
2. In stock points table, click "QR" button
3. Or: Go to stock point show → Print QR Code
4. Print/download as needed

## QR Code Data Structure
QR codes encode:
```
https://[api_url]/api/v1/locations/validate_scan?qr_code_token=[token]&[location_id]
```

This URL allows mobile app to:
1. Scan QR code
2. Validate GPS location
3. Generate unlock_token for location-specific operations
4. Track check-in/check-out at outlets and stock points

## Technical Details

### Dependencies
- **rqrcode** (~> 2.2) - QR code generation
- **wicked_pdf** (~> 2.8) - PDF rendering
- **wkhtmltopdf-binary** (~> 0.12.6) - PDF engine

### Print Layout
- Uses custom `app/views/layouts/print.html.erb`
- Includes print-only CSS media queries
- Optimized for A4 paper size
- Margin: 10mm all sides

### Token Generation
- Auto-generated on outlet/stock point creation
- Uses `SecureRandom.urlsafe_base64(32)` for security
- Stored in `qr_code_token` column
- Never changes (unique per location)

## Testing

Routes are configured:
```bash
bundle exec rails routes | grep print_qr
# Output:
# print_qr_tenant_outlet GET  /tenant/outlets/:id/print_qr(.:format)
# print_qr_tenant_stock_point GET /tenant/stock_points/:id/print_qr(.:format)
```

To test:
1. Visit outlet/stock point show page
2. Click print button
3. Print to paper or PDF
4. Scan QR code with mobile app

## Next Steps (Phase 3.2.3)
- Implement tenant dashboard views
- Build order management UI
- Create batch tracking interface
- Add status transition controls
