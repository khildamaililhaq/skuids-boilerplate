import { Controller } from "@hotwired/stimulus"

// Replaces browser datetime picker with slot-based date/hour selects.
// Users can only choose valid options based on production lead time and window period.
export default class extends Controller {
  static values = {
    minimumProductionHours: { type: Number, default: 4 },
    startHour: { type: Number, default: 4 },
    endHour: { type: Number, default: 18 },
    daysAhead: { type: Number, default: 14 }
  }

  connect() {
    if (!this.element) return

    this.input = this.element
    this.input.step = "3600"

    this.buildCustomPicker()
    this.refreshSlots()
  }

  disconnect() {
    if (this.dateSelect && this._dateHandler) {
      this.dateSelect.removeEventListener("change", this._dateHandler)
    }

    if (this.hourSelect && this._hourHandler) {
      this.hourSelect.removeEventListener("change", this._hourHandler)
    }

    if (this.pickerWrapper) {
      this.pickerWrapper.remove()
      this.pickerWrapper = null
    }

    if (this.input) {
      this.input.classList.remove("d-none")
      this.input.removeAttribute("aria-hidden")
    }
  }

  buildCustomPicker() {
    this.input.classList.add("d-none")
    this.input.setAttribute("aria-hidden", "true")

    this.pickerWrapper = document.createElement("div")
    this.pickerWrapper.className = "row g-2"

    const dateCol = document.createElement("div")
    dateCol.className = "col-12 col-md-7"
    this.dateSelect = document.createElement("select")
    this.dateSelect.className = "form-select"
    dateCol.appendChild(this.dateSelect)

    const hourCol = document.createElement("div")
    hourCol.className = "col-12 col-md-5"
    this.hourSelect = document.createElement("select")
    this.hourSelect.className = "form-select"
    hourCol.appendChild(this.hourSelect)

    this.pickerWrapper.appendChild(dateCol)
    this.pickerWrapper.appendChild(hourCol)

    const helpText = document.createElement("div")
    helpText.className = "form-text"
    helpText.textContent = "Slot tersedia mengikuti minimum waktu produksi dan window 04:00-18:00."
    this.pickerWrapper.appendChild(helpText)

    this.input.insertAdjacentElement("afterend", this.pickerWrapper)

    this._dateHandler = () => {
      this.populateHourOptions()
      this.syncInputFromSelection()
    }

    this._hourHandler = () => {
      this.syncInputFromSelection()
    }

    this.dateSelect.addEventListener("change", this._dateHandler)
    this.hourSelect.addEventListener("change", this._hourHandler)
  }

  refreshSlots() {
    this.slotsByDate = this.computeSlotsByDate()
    const dateKeys = Object.keys(this.slotsByDate)

    if (dateKeys.length === 0) {
      this.renderEmptyOptions()
      this.input.value = ""
      this.input.setCustomValidity("Tidak ada slot waktu ambil yang tersedia")
      return
    }

    this.input.setCustomValidity("")

    const currentValue = this.parseInputValue(this.input.value)
    this.populateDateOptions(dateKeys, currentValue)
    this.populateHourOptions(currentValue)
    this.syncInputFromSelection()
  }

  renderEmptyOptions() {
    this.dateSelect.disabled = true
    this.hourSelect.disabled = true
    this.dateSelect.innerHTML = ""
    this.hourSelect.innerHTML = ""

    const dateOption = document.createElement("option")
    dateOption.value = ""
    dateOption.textContent = "Tidak ada tanggal tersedia"
    this.dateSelect.appendChild(dateOption)

    const hourOption = document.createElement("option")
    hourOption.value = ""
    hourOption.textContent = "Tidak ada jam tersedia"
    this.hourSelect.appendChild(hourOption)
  }

  populateDateOptions(dateKeys, currentValue) {
    this.dateSelect.disabled = false
    this.dateSelect.innerHTML = ""

    dateKeys.forEach((dateKey) => {
      const option = document.createElement("option")
      option.value = dateKey
      option.textContent = this.dateLabel(dateKey)
      this.dateSelect.appendChild(option)
    })

    const currentDateKey = currentValue ? this.toDateKey(currentValue) : null
    const selectedDateKey = currentDateKey && dateKeys.includes(currentDateKey) ? currentDateKey : dateKeys[0]
    this.dateSelect.value = selectedDateKey
  }

  populateHourOptions(currentValue = null) {
    this.hourSelect.disabled = false
    this.hourSelect.innerHTML = ""

    const dateKey = this.dateSelect.value
    const hours = this.slotsByDate[dateKey] || []

    if (hours.length === 0) {
      this.hourSelect.disabled = true
      const emptyOption = document.createElement("option")
      emptyOption.value = ""
      emptyOption.textContent = "Tidak ada jam tersedia"
      this.hourSelect.appendChild(emptyOption)
      return
    }

    const currentHour = currentValue ? currentValue.getHours() : null

    hours.forEach((hour) => {
      const option = document.createElement("option")
      option.value = String(hour)
      option.textContent = `${this.pad(hour)}:00`
      this.hourSelect.appendChild(option)
    })

    const selectedHour = currentHour !== null && hours.includes(currentHour) ? currentHour : hours[0]
    this.hourSelect.value = String(selectedHour)
  }

  syncInputFromSelection() {
    const dateKey = this.dateSelect.value
    const hour = Number(this.hourSelect.value)

    if (!dateKey || Number.isNaN(hour)) {
      this.input.value = ""
      this.input.setCustomValidity("Waktu ambil tidak valid")
      return
    }

    const [year, month, day] = dateKey.split("-").map((v) => Number(v))
    const selected = new Date(year, month - 1, day, hour, 0, 0, 0)

    if (!this.isSelectableSlot(selected)) {
      this.input.value = ""
      this.input.setCustomValidity(this.minimumDateMessage())
      return
    }

    this.input.value = this.toDatetimeLocal(selected)
    this.input.setCustomValidity("")
  }

  computeSlotsByDate() {
    const slotsByDate = {}
    const minimum = this.minimumAllowedDateTime()
    const endDate = new Date(minimum)
    endDate.setDate(endDate.getDate() + this.daysAheadValue)

    for (
      let day = new Date(minimum.getFullYear(), minimum.getMonth(), minimum.getDate());
      day <= endDate;
      day.setDate(day.getDate() + 1)
    ) {
      const dayStart = new Date(
        day.getFullYear(),
        day.getMonth(),
        day.getDate(),
        this.startHourValue,
        0,
        0,
        0
      )
      const dayEnd = new Date(
        day.getFullYear(),
        day.getMonth(),
        day.getDate(),
        this.endHourValue,
        0,
        0,
        0
      )

      const effectiveStart = dayStart < minimum ? minimum : dayStart
      const firstHour = effectiveStart.getMinutes() > 0 ? effectiveStart.getHours() + 1 : effectiveStart.getHours()

      const hours = []
      for (let hour = firstHour; hour <= dayEnd.getHours(); hour += 1) {
        hours.push(hour)
      }

      if (hours.length > 0) {
        slotsByDate[this.toDateKey(day)] = hours
      }
    }

    return slotsByDate
  }

  minimumAllowedDateTime() {
    const now = new Date()
    const withLeadTime = new Date(now.getTime() + this.minimumProductionHoursValue * 60 * 60 * 1000)
    const rounded = this.roundUpToHour(withLeadTime)

    const windowStart = new Date(
      rounded.getFullYear(),
      rounded.getMonth(),
      rounded.getDate(),
      this.startHourValue,
      0,
      0,
      0
    )
    const windowEnd = new Date(
      rounded.getFullYear(),
      rounded.getMonth(),
      rounded.getDate(),
      this.endHourValue,
      0,
      0,
      0
    )

    if (rounded < windowStart) return windowStart
    if (rounded > windowEnd) return this.tomorrowAtStart(rounded)
    return rounded
  }

  isSelectableSlot(dateTime) {
    const minimum = this.minimumAllowedDateTime()
    if (dateTime < minimum) return false

    const hour = dateTime.getHours()
    if (hour < this.startHourValue || hour > this.endHourValue) return false

    return dateTime.getMinutes() === 0 && dateTime.getSeconds() === 0
  }

  minimumDateMessage() {
    return `Waktu ambil minimal ${this.toDisplay(this.minimumAllowedDateTime())}`
  }

  tomorrowAtStart(referenceDate) {
    const next = new Date(
      referenceDate.getFullYear(),
      referenceDate.getMonth(),
      referenceDate.getDate(),
      this.startHourValue,
      0,
      0,
      0
    )
    next.setDate(next.getDate() + 1)
    return next
  }

  roundUpToHour(date) {
    const rounded = new Date(date)
    if (rounded.getMinutes() > 0 || rounded.getSeconds() > 0 || rounded.getMilliseconds() > 0) {
      rounded.setHours(rounded.getHours() + 1)
    }
    rounded.setMinutes(0, 0, 0)
    return rounded
  }

  toDateKey(date) {
    return `${date.getFullYear()}-${this.pad(date.getMonth() + 1)}-${this.pad(date.getDate())}`
  }

  dateLabel(dateKey) {
    const [year, month, day] = dateKey.split("-").map((v) => Number(v))
    const date = new Date(year, month - 1, day)

    return date.toLocaleDateString("id-ID", {
      weekday: "short",
      day: "2-digit",
      month: "short",
      year: "numeric"
    })
  }

  parseInputValue(value) {
    const parsed = new Date(value)
    if (Number.isNaN(parsed.getTime())) return null
    return parsed
  }

  toDisplay(date) {
    return `${this.pad(date.getDate())}-${this.pad(date.getMonth() + 1)}-${date.getFullYear()} ${this.pad(date.getHours())}:00`
  }

  toDatetimeLocal(date) {
    const year = date.getFullYear()
    const month = this.pad(date.getMonth() + 1)
    const day = this.pad(date.getDate())
    const hour = this.pad(date.getHours())
    const minute = this.pad(date.getMinutes())

    return `${year}-${month}-${day}T${hour}:${minute}`
  }

  pad(number) {
    return String(number).padStart(2, "0")
  }
}
