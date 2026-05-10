# Pick Time UI Implementation Guide — Android

**Last Updated:** March 19, 2026  
**API Version:** v2  
**Related:** [Reseller Cart API](RESELLER_CART_API.md), [ProductPurchaseOrder Model](../app/models/product_purchase_order.rb)

---

## Table of Contents

1. [Overview](#overview)
2. [Pick Time Constraints](#pick-time-constraints)
3. [Slot Generation Algorithm](#slot-generation-algorithm)
4. [UI/UX Design](#uiux-design)
5. [Implementation Steps](#implementation-steps)
6. [Code Examples](#code-examples)
7. [Error Handling](#error-handling)
8. [Testing](#testing)

---

## Overview

The **pick_time** is the scheduled time when the reseller will pick up their purchase order from the supplier. Instead of requiring users to type an exact datetime, the Android app should:

1. **Display available hourly slots** (client-side computation for instant feedback)
2. **Restrict choices** based on business rules
3. **Let users select a date and hour** via simple UI controls
4. **Send the selected datetime** to the checkout endpoint as `pick_time`

This mirrors the [tenant web interface](#web-reference) which uses cascading dropdowns (date → hour).

---

## Pick Time Constraints

### Rule 1: Hourly Alignment ⏰

- Pick time **must be on the hour** (minutes and seconds = 0)
- **Valid:** `2026-03-19T10:00:00`
- **Invalid:** `2026-03-19T10:30:00`

### Rule 2: Operational Window 🏢

- Pick time **must be between 04:00 and 18:00**
- **Valid:** `2026-03-19T04:00:00`, `2026-03-19T18:00:00`
- **Invalid:** `2026-03-19T03:00:00`, `2026-03-19T19:00:00`

### Rule 3: Not in the Past ⏳

- Pick time **cannot be earlier than now**
- Checked at checkout time against the server clock
- **Client should still enforce this** to provide immediate feedback

### Rule 4: Post-3pm Same-Day Restriction 📋

**If the order is created after 15:00 (3pm), pick_time must be next day or later.**

Example scenarios:

| Created At      | Earliest Pick Time | Reason                                  |
|-----------------|-------------------|----------------------------------------|
| 14:59           | Today 16:00       | Before 3pm → same day allowed          |
| 15:00           | Tomorrow 04:00    | At/after 3pm → next day minimum        |
| 15:01           | Tomorrow 04:00    | After 3pm → next day minimum           |
| Today 20:00     | Tomorrow 04:00    | After 3pm → next day minimum           |

---

## Slot Generation Algorithm

### Constants

```kotlin
const val PICKUP_START_HOUR = 4          // 04:00
const val PICKUP_END_HOUR = 18           // 18:00
const val LOOK_AHEAD_DAYS = 14           // How many days in future to show
const val PROD_LEAD_TIME_HOURS = 4       // Minimum production hours
```

### Algorithm: Compute Available Slots

```
Function: computeAvailableSlots(currentTime: DateTime) -> Map<Date, List<Hour>>

1. Create an empty slots map: slotsPerDate = {}

2. Get reference time in local timezone
   referenceTime = currentTime.toLocalTimeZone()

3. Determine if post_3pm rule applies
   isPost3pm = (referenceTime.hour > 15) OR 
              (referenceTime.hour == 15 AND (min > 0 OR sec > 0))

4. If post_3pm, set earliest date to tomorrow
   If NOT post_3pm, set earliest date to today

5. Loop through LOOK_AHEAD_DAYS (14 days)
   For each date starting from earliest date:
   
   a) For each hour in range [PICKUP_START_HOUR, PICKUP_END_HOUR]:
      - Create datetime: candidate = date at hour:00
      
      b) Check if candidate is in the future:
         If NOT post_3pm and candidate is today:
            Only add if candidate > (referenceTime + PROD_LEAD_TIME_HOURS)
         Else (next day or later):
            Always add (it's in the future)
      
      c) If valid, add to slotsPerDate[date].append(hour)

6. Return slotsPerDate (sorted by date, hours ascending)
```

### Pseudocode Implementation

```kotlin
fun computeAvailableSlots(currentTime: LocalDateTime = LocalDateTime.now()): Map<LocalDate, List<Int>> {
    val slots = mutableMapOf<LocalDate, MutableList<Int>>()
    
    val now = currentTime
    val isPost3pm = now.hour > 15 || (now.hour == 15 && (now.minute > 0 || now.second > 0))
    
    // Start date depends on post-3pm rule
    val startDate = if (isPost3pm) LocalDate.now().plusDays(1) else LocalDate.now()
    
    // Look ahead 14 days
    for (daysOffset in 0 until LOOK_AHEAD_DAYS) {
        val date = startDate.plusDays(daysOffset.toLong())
        val hoursForDate = mutableListOf<Int>()
        
        for (hour in PICKUP_START_HOUR..PICKUP_END_HOUR) {
            val candidate = LocalDateTime.of(date, LocalTime.of(hour, 0, 0))
            
            // For today (if not post-3pm), enforce minimum production lead time
            val isValidSlot = if (!isPost3pm && date == LocalDate.now()) {
                candidate.isAfter(now.plusHours(PROD_LEAD_TIME_HOURS.toLong()))
            } else {
                // For future dates, all hours are valid
                true
            }
            
            if (isValidSlot) {
                hoursForDate.add(hour)
            }
        }
        
        if (hoursForDate.isNotEmpty()) {
            slots[date] = hoursForDate
        }
    }
    
    return slots
}
```

---

## UI/UX Design

### Layout Strategy

Similar to the **tenant web interface**, use a **two-step selection** pattern:

```
┌─────────────────────────────────────┐
│  Waktu Ambil (Pick Time)            │
│                                     │
│  ┌──────────────────────────────┐   │
│  │ Tanggal ▼                    │   │ ← Date Spinner/Dropdown
│  │ [18 Mar 2026               ] │   │
│  └──────────────────────────────┘   │
│                                     │
│  ┌──────────────────────────────┐   │
│  │ Jam ▼                        │   │ ← Hour Spinner/Dropdown
│  │ [10:00                      ] │   │
│  └──────────────────────────────┘   │
│                                     │
│  ℹ️ Tersedia: 04:00 s/d 18:00        │ ← Help text
│     (Minimum 4 jam produksi)        │
│                                     │
└─────────────────────────────────────┘
```

### Component Choices

#### Option A: Native Android Spinners (Recommended for Simplicity)

```kotlin
<LinearLayout
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:orientation="vertical"
    android:padding="16dp">
    
    <TextView
        android:text="Waktu Ambil"
        android:textStyle="bold"
        android:textSize="14sp"
        android:layout_marginBottom="8dp" />
    
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:layout_marginBottom="8dp">
        
        <!-- Date Spinner -->
        <Spinner
            android:id="@+id/dateSpinner"
            android:layout_width="0dp"
            android:layout_height="48dp"
            android:layout_weight="0.6"
            android:layout_marginEnd="8dp" />
        
        <!-- Hour Spinner -->
        <Spinner
            android:id="@+id/hourSpinner"
            android:layout_width="0dp"
            android:layout_height="48dp"
            android:layout_weight="0.4" />
    </LinearLayout>
    
    <!-- Help text -->
    <TextView
        android:text="Slot tersedia: 04:00 – 18:00 (min. 4 jam produksi)"
        android:textSize="12sp"
        android:textColor="@color/text_secondary"
        android:layout_marginTop="8dp" />
</LinearLayout>
```

#### Option B: Material DatePicker + TimePicker (Modern UX)

```kotlin
// Show Material date picker first
MaterialDatePicker.Builder.datePicker()
    .setSelection(MaterialDatePicker.todayInUtcMillis())
    .build()
    .apply {
        addOnPositiveButtonClickListener { selection ->
            selectedDate = selection
            showTimePicker()
        }
    }
    .show(supportFragmentManager, "DATE_PICKER")
```

---

## Implementation Steps

### Step 1: Add Pick Time Model

```kotlin
data class PickTimeSlots(
    val slotsByDate: Map<LocalDate, List<Int>>, // date -> list of hours [4..18]
    val selectedDate: LocalDate? = null,
    val selectedHour: Int? = null
) {
    fun toDateTime(): LocalDateTime? {
        return if (selectedDate != null && selectedHour != null) {
            LocalDateTime.of(selectedDate, LocalTime.of(selectedHour, 0, 0))
        } else null
    }
}
```

### Step 2: Create Slot Generator Utility

```kotlin
object PickTimeSlotGenerator {
    private const val PICKUP_START_HOUR = 4
    private const val PICKUP_END_HOUR = 18
    private const val LOOK_AHEAD_DAYS = 14
    private const val PROD_LEAD_TIME_HOURS = 4L
    
    fun generateSlots(
        currentTime: LocalDateTime = LocalDateTime.now()
    ): Map<LocalDate, List<Int>> {
        val slots = mutableMapOf<LocalDate, MutableList<Int>>()
        val now = currentTime
        
        // Check if current time is after 15:00
        val isPost3pm = now.hour > 15 || (now.hour == 15 && now.minute > 0)
        
        // Determine start date
        val startDate = if (isPost3pm) {
            LocalDate.now().plusDays(1)
        } else {
            LocalDate.now()
        }
        
        // Generate 14 days of slots
        for (dayOffset in 0 until LOOK_AHEAD_DAYS) {
            val date = startDate.plusDays(dayOffset.toLong())
            val validHours = mutableListOf<Int>()
            
            for (hour in PICKUP_START_HOUR..PICKUP_END_HOUR) {
                val slotDateTime = LocalDateTime.of(date, LocalTime.of(hour, 0, 0))
                
                // Check minimum production lead time for today
                val isValid = if (date == LocalDate.now() && !isPost3pm) {
                    slotDateTime.isAfter(now.plusHours(PROD_LEAD_TIME_HOURS))
                } else {
                    true
                }
                
                if (isValid) {
                    validHours.add(hour)
                }
            }
            
            if (validHours.isNotEmpty()) {
                slots[date] = validHours
            }
        }
        
        return slots
    }
    
    fun formatHour(hour: Int): String {
        return String.format("%02d:00", hour)
    }
    
    fun formatDate(date: LocalDate): String {
        val formatter = DateTimeFormatter.ofPattern("d MMM yyyy", Locale("id", "ID"))
        return date.format(formatter)
    }
}
```

### Step 3: Create Spinner Adapters

```kotlin
class DateSpinnerAdapter(
    context: Context,
    private val dates: List<LocalDate>
) : ArrayAdapter<LocalDate>(context, android.R.layout.simple_spinner_item, dates) {
    
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = super.getView(position, convertView, parent) as TextView
        val date = dates[position]
        view.text = PickTimeSlotGenerator.formatDate(date)
        return view
    }
    
    override fun getDropDownView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = super.getDropDownView(position, convertView, parent) as TextView
        val date = dates[position]
        view.text = PickTimeSlotGenerator.formatDate(date)
        return view
    }
}

class HourSpinnerAdapter(
    context: Context,
    private val hours: List<Int>
) : ArrayAdapter<Int>(context, android.R.layout.simple_spinner_item, hours) {
    
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = super.getView(position, convertView, parent) as TextView
        val hour = hours[position]
        view.text = PickTimeSlotGenerator.formatHour(hour)
        return view
    }
    
    override fun getDropDownView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = super.getDropDownView(position, convertView, parent) as TextView
        val hour = hours[position]
        view.text = PickTimeSlotGenerator.formatHour(hour)
        return view
    }
}
```

### Step 4: Integrate into Checkout Fragment

```kotlin
class CheckoutFragment : Fragment() {
    
    private val viewModel: CheckoutViewModel by viewModels()
    
    private lateinit var dateSpinner: Spinner
    private lateinit var hourSpinner: Spinner
    
    private var pickTimeSlots: Map<LocalDate, List<Int>> = emptyMap()
    private var selectedDate: LocalDate? = null
    private var selectedHour: Int? = null
    
    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)
        
        dateSpinner = view.findViewById(R.id.dateSpinner)
        hourSpinner = view.findViewById(R.id.hourSpinner)
        
        // Generate available slots
        pickTimeSlots = PickTimeSlotGenerator.generateSlots()
        
        if (pickTimeSlots.isEmpty()) {
            showError("Tidak ada slot waktu ambil yang tersedia")
            return
        }
        
        // Setup date spinner
        val dates = pickTimeSlots.keys.toList()
        val dateAdapter = DateSpinnerAdapter(requireContext(), dates)
        dateSpinner.adapter = dateAdapter
        
        dateSpinner.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
            override fun onItemSelected(parent: AdapterView<*>?, v: View?, position: Int, id: Long) {
                selectedDate = dates[position]
                updateHourSpinner()
            }
            
            override fun onNothingSelected(parent: AdapterView<*>?) {}
        }
        
        // Select first date by default
        dateSpinner.setSelection(0)
        selectedDate = dates.firstOrNull()
        updateHourSpinner()
    }
    
    private fun updateHourSpinner() {
        selectedDate?.let { date ->
            val hours = pickTimeSlots[date] ?: emptyList()
            val hourAdapter = HourSpinnerAdapter(requireContext(), hours)
            hourSpinner.adapter = hourAdapter
            
            hourSpinner.onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
                override fun onItemSelected(parent: AdapterView<*>?, v: View?, position: Int, id: Long) {
                    selectedHour = hours.getOrNull(position)
                }
                
                override fun onNothingSelected(parent: AdapterView<*>?) {}
            }
            
            hourSpinner.setSelection(0)
            selectedHour = hours.firstOrNull()
        }
    }
    
    fun getSelectedPickTime(): LocalDateTime? {
        return if (selectedDate != null && selectedHour != null) {
            LocalDateTime.of(selectedDate!!, LocalTime.of(selectedHour!!, 0, 0))
        } else null
    }
    
    fun proceedToCheckout() {
        val pickTime = getSelectedPickTime() ?: run {
            showError("Pilih waktu ambil terlebih dahulu")
            return
        }
        
        val paymentMethod = getSelectedPaymentMethod()
        val deliveryMethod = getSelectedDeliveryMethod()
        
        // Call API with pick_time
        viewModel.checkout(
            paymentMethod = paymentMethod,
            deliveryMethod = deliveryMethod,
            pickTime = pickTime.toString() // ISO8601 format
        )
    }
}
```

---

## Code Examples

### Example 1: Complete ViewModel

```kotlin
class CheckoutViewModel : ViewModel() {
    
    private val apiService: ResellersApi = RetrofitClient.create()
    
    private val _checkoutResult = MutableLiveData<Result<ProductPurchaseOrder>>()
    val checkoutResult: LiveData<Result<ProductPurchaseOrder>> = _checkoutResult
    
    fun checkout(
        paymentMethod: String,
        deliveryMethod: String,
        pickTime: String  // ISO8601 -> "2026-03-19T10:00:00"
    ) {
        viewModelScope.launch {
            try {
                val request = CheckoutRequest(
                    payment_method = paymentMethod,
                    delivery_method = deliveryMethod,
                    pick_time = pickTime
                )
                
                val response = apiService.checkout(request)
                _checkoutResult.value = Result.Success(response)
                
            } catch (e: HttpException) {
                val errorBody = e.response()?.errorBody()?.string()
                val error = parseError(errorBody)
                _checkoutResult.value = Result.Error(error)
                
            } catch (e: Exception) {
                _checkoutResult.value = Result.Error("Network error: ${e.message}")
            }
        }
    }
    
    private fun parseError(body: String?): String {
        return try {
            val json = JSONObject(body ?: "{}")
            json.optString("message", "Unknown error")
        } catch (e: Exception) {
            "Unknown error"
        }
    }
}

data class CheckoutRequest(
    val payment_method: String,
    val delivery_method: String,
    val pick_time: String  // ISO8601 format with timezone
)
```

### Example 2: API Service Interface

```kotlin
interface ResellersApi {
    
    @POST("/api/v2/reseller/cart/checkout")
    suspend fun checkout(
        @Body request: CheckoutRequest
    ): ProductPurchaseOrder
    
    @GET("/api/v2/reseller/cart")
    suspend fun getCart(): CartResponse
}

data class ProductPurchaseOrder(
    val id: Int,
    val status: String,
    val payment_method: String,
    val delivery_method: String,
    val pick_time: String,
    val total_amount: Double,
    val plan_items: List<PlanItem>
)

data class PlanItem(
    val id: Int,
    val item_id: Int,
    val item_type: String,
    val item_name: String,
    val quantity: Double,
    val unit_price: Double,
    val total_price: Double
)
```

### Example 3: DateTime Conversion Utility

```kotlin
object DateTimeUtils {
    private val isoFormatter = DateTimeFormatter.ISO_LOCAL_DATE_TIME
    private val isoWithTimezoneFormatter = DateTimeFormatter.ISO_OFFSET_DATE_TIME
    
    /**
     * Convert LocalDateTime to ISO8601 string with timezone
     * Example: "2026-03-19T10:00:00+07:00"
     */
    fun toIso8601WithTimezone(dateTime: LocalDateTime): String {
        val zoneId = ZoneId.systemDefault()
        val zonedDateTime = dateTime.atZone(zoneId)
        return isoWithTimezoneFormatter.format(zonedDateTime)
    }
    
    /**
     * Parse ISO8601 datetime from server
     */
    fun parseServerDateTime(isoString: String): LocalDateTime {
        return LocalDateTime.parse(isoString, isoFormatter)
    }
}
```

---

## Error Handling

### Server Validation Errors

The server will reject invalid pick_time with **422 Unprocessable Entity**:

```json
{
  "error": "Validation failed",
  "message": "Pick time must be set on the hour"
}
```

### Possible Error Messages

| Error Message | Cause | Client Action |
|---------------|-------|---------------|
| `cannot be in the past` | Selected time < now | Show toast, regenerate slots |
| `must be set on the hour` | Minutes/seconds ≠ 0 | Re-generate slots (should not occur) |
| `must be between 04:00 and 18:00` | Hour outside window | Re-generate slots (should not occur) |
| `must be at least next day for orders created after 15:00` | Post-3pm same-day violation | Re-generate slots, select tomorrow |

### Implementation

```kotlin
fun handleCheckoutError(message: String) {
    when {
        message.contains("in the past") -> {
            showToast("Waktu ambil sudah berlalu. Silakan pilih slot lain.")
            // Regenerate slots (current time changed)
            pickTimeSlots = PickTimeSlotGenerator.generateSlots()
            updateSpinners()
        }
        message.contains("on the hour") -> {
            showToast("Waktu ambil harus pada jam yang bulat (xx:00).")
        }
        message.contains("04:00 and 18:00") -> {
            showToast("Waktu ambil harus antara 04:00 – 18:00.")
        }
        message.contains("next day") -> {
            showToast("Pesanan setelah jam 15:00 harus diambil besok atau kemudian.")
            dateSpinner.setSelection(1) // Select next day
        }
        else -> showToast("Validasi gagal: $message")
    }
}
```

---

## Testing

### Unit Tests: Slot Generation

```kotlin
class PickTimeSlotGeneratorTest {
    
    @Test
    fun testSlotsBeforePostThreepm() {
        // 10:00 AM (before 3pm)
        val time = LocalDateTime.of(
            LocalDate.of(2026, 3, 19),
            LocalTime.of(10, 0, 0)
        )
        
        val slots = PickTimeSlotGenerator.generateSlots(time)
        
        // Today should have slots starting from 14:00 (10:00 + 4 hour lead time)
        assert(slots.containsKey(LocalDate.of(2026, 3, 19)))
        assert(slots[LocalDate.of(2026, 3, 19)]!!.first() >= 14)
    }
    
    @Test
    fun testSlotsAfterPostThreepm() {
        // 16:00 (after 3pm)
        val time = LocalDateTime.of(
            LocalDate.of(2026, 3, 19),
            LocalTime.of(16, 0, 0)
        )
        
        val slots = PickTimeSlotGenerator.generateSlots(time)
        
        // Today should NOT be in slots
        assert(!slots.containsKey(LocalDate.of(2026, 3, 19)))
        
        // Tomorrow should be first date
        assert(slots.containsKey(LocalDate.of(2026, 3, 20)))
        assert(slots[LocalDate.of(2026, 3, 20)]!!.first() == 4)
    }
    
    @Test
    fun testAtExactlyThreepm() {
        // Exactly 15:00
        val time = LocalDateTime.of(
            LocalDate.of(2026, 3, 19),
            LocalTime.of(15, 0, 0)
        )
        
        val slots = PickTimeSlotGenerator.generateSlots(time)
        
        // Post-3pm rule applies at 15:00 exactly
        assert(!slots.containsKey(LocalDate.of(2026, 3, 19)))
    }
    
    @Test
    fun testSlotExhaustionNextDaySameHour() {
        // 19:30 (evening, after hours)
        val time = LocalDateTime.of(
            LocalDate.of(2026, 3, 19),
            LocalTime.of(19, 30, 0)
        )
        
        val slots = PickTimeSlotGenerator.generateSlots(time)
        
        // Today should NOT exist
        assert(!slots.containsKey(LocalDate.of(2026, 3, 19)))
        
        // Tomorrow should start from 04:00
        assert(slots[LocalDate.of(2026, 3, 20)]!!.first() == 4)
    }
}
```

### Integration Test: Checkout with Pick Time

```kotlin
@RunWith(AndroidTestRunner::class)
class CheckoutIntegrationTest {
    
    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()
    
    private lateinit var viewModel: CheckoutViewModel
    
    @Before
    fun setup() {
        viewModel = CheckoutViewModel()
    }
    
    @Test
    fun testCheckoutWithValidPickTime() = runTest {
        val pickTime = "2026-03-20T10:00:00+07:00"
        
        viewModel.checkout(
            paymentMethod = "transfer",
            deliveryMethod = "pickup",
            pickTime = pickTime
        )
        
        val result = viewModel.checkoutResult.getOrAwaitValue()
        assert(result is Result.Success)
        
        val order = (result as Result.Success).data
        assertEquals(order.pick_time, "20 Mar 2026 10:00")
    }
}
```

---

## Web Reference

For comparison, the web implementation uses the **Stimulus controller** in:  
`app/javascript/controllers/pick_time_constraints_controller.js`

Key features:
- Dynamic slot computation
- Cascading date → hour selectors
- Real-time validation
- Help text in Bahasa Indonesia

The Android implementation should mirror this UX pattern while using native Android components.

---

## Localization (Bahasa Indonesia)

All UI strings should be in Bahasa Indonesia:

| English | Bahasa Indonesia |
|---------|------------------|
| Pick Time | Waktu Ambil |
| Date | Tanggal |
| Hour | Jam |
| Available slots: 04:00 - 18:00 | Slot tersedia: 04:00 – 18:00 |
| Min. 4 hours production time | Min. 4 jam produksi |
| Please select a pick time | Pilih waktu ambil terlebih dahulu |
| Time in the past | Waktu ambil sudah berlalu |
| No available slots | Tidak ada slot yang tersedia |
| Error | Kesalahan |

---

## Checklist

- [ ] Implement slot generation algorithm (client-side)
- [ ] Create date and hour spinners or pickers
- [ ] Add minimum production lead time logic
- [ ] Implement post-3pm next-day rule
- [ ] Convert LocalDateTime to ISO8601 with timezone
- [ ] Pass `pick_time` to checkout API
- [ ] Handle validation errors from server
- [ ] Display help text with constraints
- [ ] Test edge cases (post-3pm, midnight, etc.)
- [ ] Localize all strings to Bahasa Indonesia
- [ ] Add unit tests for slot generation
- [ ] Add integration tests for checkout

---

## FAQ

**Q: Why do we need to compute slots client-side?**  
A: Instant feedback without network latency. Users see available slots immediately when they open the checkout screen.

**Q: Can users select any time on the API?**  
A: No. The server will reject invalid pick times with 422 status. Always validate client-side first.

**Q: What if the user's device time is wrong?**  
A: Server validates against the server's clock. Device time mismatch will be caught at checkout, show error, and user can adjust.

**Q: Do we need to refresh slots if user waits before checking out?**  
A: Recommended. If > 10 minutes pass, regenerate slots to handle time-of-check vs time-of-use gaps.

**Q: What timezone should we use for the API?**  
A: Always send ISO8601 with the device's local timezone (+07:00 for Jakarta). Example: `2026-03-19T10:00:00+07:00`

