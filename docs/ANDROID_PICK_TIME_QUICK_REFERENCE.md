# Pick Time UI — Android Quick Reference

## TL;DR

Show **two cascading spinners**: Date → Hour

```
Tanggal: [18 Mar 2026 ▼]
Jam:     [10:00         ▼]
```

---

## Key Constraints

| Constraint | Rule |
|-----------|------|
| **Hourly** | Minutes & seconds = 0 |
| **Window** | 04:00–18:00 only |
| **Future** | Cannot be in the past |
| **Post-3pm** | After 15:00 → next day minimum |

---

## Slot Generation (Pseudocode)

```
FOR each day (today to +14 days):
  IF current_time > 15:00:
    START from tomorrow
  
  FOR each hour (04 to 18):
    IF today_before_3pm:
      only add if (hour > current_hour + 4)
    ELSE:
      add all hours in window
```

---

## Implementation Checklist

1. **Model**: Create data class with slots map
2. **Generator**: `PickTimeSlotGenerator.generateSlots(now)`
3. **Adapter**: Custom Spinner adapter for dates & hours
4. **Fragment**: Hook up spinners to slot map
5. **Checkout**: Pass `pick_time` to API as ISO8601 string
6. **Errors**: Handle 422 validation errors & regenerate

---

## Code Template

```kotlin
// 1. Generate available slots
val slots = PickTimeSlotGenerator.generateSlots()

// 2. Setup date spinner
val dates = slots.keys.toList()
dateSpinner.adapter = DateSpinnerAdapter(context, dates)

// 3. Listen to date changes, update hours
dateSpinner.onItemSelectedListener = { position ->
  val date = dates[position]
  val hours = slots[date]!!
  hourSpinner.adapter = HourSpinnerAdapter(context, hours)
}

// 4. On checkout, get selected datetime
val pickTime = LocalDateTime.of(selectedDate, LocalTime.of(selectedHour, 0, 0))

// 5. Convert to ISO8601 string
val isoString = DateTimeUtils.toIso8601WithTimezone(pickTime)
// Result: "2026-03-19T10:00:00+07:00"

// 6. Send to API
viewModel.checkout(
  payment_method = "transfer",
  delivery_method = "pickup",
  pick_time = isoString
)
```

---

## Error Messages (Server Responses)

```json
{
  "error": "Validation failed",
  "message": "pick_time must be set on the hour"
}
```

**Possible messages:**
- `cannot be in the past`
- `must be set on the hour`
- `must be between 04:00 and 18:00`
- `must be at least next day for orders created after 15:00`

---

## UI Example (XML Layout)

```xml
<LinearLayout android:orientation="vertical" android:padding="16dp">
    <TextView android:text="Waktu Ambil" android:textStyle="bold" />
    
    <LinearLayout android:orientation="horizontal">
        <Spinner android:id="@+id/dateSpinner" android:layout_weight="0.6" />
        <Spinner android:id="@+id/hourSpinner" android:layout_weight="0.4" />
    </LinearLayout>
    
    <TextView android:text="Slot: 04:00–18:00 (min. 4 jam produksi)"
              android:textSize="12sp"
              android:textColor="@android:color/darker_gray" />
</LinearLayout>
```

---

## Testing

```kotlin
@Test
fun testPostThreePmNextDayRule() {
  val time = LocalDateTime.of(LocalDate(2026, 3, 19), LocalTime(16, 0))
  val slots = PickTimeSlotGenerator.generateSlots(time)
  
  assert(!slots.containsKey(LocalDate(2026, 3, 19))) // Today excluded
  assert(slots.containsKey(LocalDate(2026, 3, 20)))  // Tomorrow included
}
```

---

## API Endpoint

```
POST /api/v2/reseller/cart/checkout
Content-Type: application/json
Authorization: Bearer <token>

{
  "payment_method": "transfer",
  "delivery_method": "pickup",
  "pick_time": "2026-03-19T10:00:00+07:00"  ← Must be hourly, within 04-18, not past, post-3pm rule
}
```

**Response 201:**
```json
{
  "id": 88,
  "status": "draft",
  "pick_time": "19 Mar 2026 10:00",
  "total_amount": 42500.0,
  ...
}
```

**Response 422:**
```json
{
  "error": "Validation failed",
  "message": "..."  ← See error messages above
}
```

---

## Files & References

- **Full guide**: [ANDROID_PICK_TIME_UI_GUIDELINE.md](ANDROID_PICK_TIME_UI_GUIDELINE.md)
- **API doc**: [RESELLER_CART_API.md](RESELLER_CART_API.md#46-post-cartcheckout--checkout)
- **Web reference**: `app/javascript/controllers/pick_time_constraints_controller.js`
- **Model validations**: `app/models/product_purchase_order.rb`

---

## Constants

```kotlin
const val PICKUP_START_HOUR = 4          // 04:00
const val PICKUP_END_HOUR = 18           // 18:00  
const val LOOK_AHEAD_DAYS = 14           // Days to show
const val PROD_LEAD_TIME_HOURS = 4L      // Min production time
```

---

## Example Slot Output

```
18 Mar 2026: [14, 15, 16, 17, 18]
19 Mar 2026: [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18]
20 Mar 2026: [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18]
...
```

(Today after 2pm: starts at 2pm + 4 hours = 6pm? No! constraint is min 4 hours from NOW, not from current hour)

---

**Need details?** → See [ANDROID_PICK_TIME_UI_GUIDELINE.md](ANDROID_PICK_TIME_UI_GUIDELINE.md)
