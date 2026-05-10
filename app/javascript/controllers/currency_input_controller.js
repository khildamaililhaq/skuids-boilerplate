import { Controller } from "@hotwired/stimulus"

// Currency input controller for IDR formatting
// Formats numbers with thousand separators (dots) as you type
export default class extends Controller {
  connect() {
    this.formatInput()
    this.form = this.element.closest('form')
    if (this.form) {
      this.boundBeforeSubmit = this.beforeSubmit.bind(this)
      this.form.addEventListener('submit', this.boundBeforeSubmit)
    }
  }

  disconnect() {
    if (this.form) {
      this.form.removeEventListener('submit', this.boundBeforeSubmit)
    }
  }

  formatInput() {
    const input = this.element
    if (input.value) {
      let value = input.value.toString()

      // Heuristic: Detect raw Rails decimal (e.g., "1000.0" or "1000.00")
      // These have a dot but are not yet formatted with Indonesian thousand separators.
      // Indonesian thousand separators are dots followed by exactly 3 digits.
      // If we see a dot followed by != 3 digits, it's a decimal point from the database.
      if (value.includes('.') && !value.includes(',')) {
        const parts = value.split('.')
        if (parts.length === 2 && parts[1].length !== 3) {
          value = parts[0]
        }
      }

      let cleanValue = value.replace(/\D/g, '')
      input.value = this.formatNumber(cleanValue)
    }
  }

  // Format number with dots as thousand separators (Indonesian format)
  formatNumber(num) {
    return num.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ".")
  }

  // Parse formatted number back to integer
  parseNumber(str) {
    // Remove thousand separators (dots)
    let cleaned = str.toString().replace(/\./g, '')
    // Handle potential decimal part if it somehow got in (strip it)
    cleaned = cleaned.split(',')[0].split('.')[0]
    return parseInt(cleaned, 10) || 0
  }

  // Handle input event
  input(event) {
    const input = event.target
    const cursorPosition = input.selectionStart
    const oldLength = input.value.length

    // Get raw number value, removing anything not a digit
    let rawValue = input.value.replace(/\D/g, '')

    // Format the value
    input.value = rawValue ? this.formatNumber(rawValue) : ''

    // Adjust cursor position to account for added/removed dots
    const newLength = input.value.length
    const newPosition = cursorPosition + (newLength - oldLength)
    input.setSelectionRange(newPosition, newPosition)
  }

  // Before form submit, convert to raw number
  beforeSubmit(event) {
    const input = this.element
    // Only update the value if it exists, otherwise it might clear required fields
    if (input.value) {
      input.value = this.parseNumber(input.value)
    }
  }
}
