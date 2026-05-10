import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["form", "filterInput", "activeFilters"]
  static values = { filterableColumns: Array }

  connect() {
    this.updateActiveFilters()
  }

  // Track input changes and update active filters display
  filterInputChanged(event) {
    this.updateActiveFilters()
  }

  // Update active filters display based on current form values
  updateActiveFilters() {
    const formData = new FormData(this.formTarget)
    const activeFilters = {}

    // Extract q[*] params and group by field
    for (let [key, value] of formData.entries()) {
      if (key.startsWith("q[") && key.endsWith("]")) {
        const fieldName = key.slice(2, -1) // Extract field name from q[field_name]
        if (value && value.trim() !== "") {
          activeFilters[fieldName] = value
        }
      }
    }

    // Render active filters (grouped by base field for date ranges)
    this.renderActiveFilters(activeFilters)
  }

  renderActiveFilters(activeFilters) {
    const container = this.activeFiltersTarget
    const processed = new Set()
    
    if (Object.keys(activeFilters).length === 0) {
      container.innerHTML = ""
      return
    }

    let html = '<small class="text-muted me-2">Active filters:</small>'
    
    for (const [key, value] of Object.entries(activeFilters)) {
      if (processed.has(key)) continue
      
      // Check if this is a date range (gteq/lteq pair)
      const baseField = key.replace(/_gteq$|_lteq$/, "")
      const isGteq = key.endsWith("_gteq")
      const isLteq = key.endsWith("_lteq")
      
      if ((isGteq || isLteq) && baseField !== key) {
        // This is part of a date range
        const gteqKey = `${baseField}_gteq`
        const lteqKey = `${baseField}_lteq`
        
        if (!processed.has(gteqKey) && !processed.has(lteqKey)) {
          const gteqVal = activeFilters[gteqKey]
          const lteqVal = activeFilters[lteqKey]
          
          // Show as single badge: "Created At: 2025-01-01 to 2025-01-31"
          let rangeDisplay = ""
          if (gteqVal && lteqVal) {
            rangeDisplay = `${gteqVal} to ${lteqVal}`
          } else if (gteqVal) {
            rangeDisplay = `from ${gteqVal}`
          } else if (lteqVal) {
            rangeDisplay = `to ${lteqVal}`
          }
          
          if (rangeDisplay) {
            const label = this.formatLabel(baseField)
            html += `<span class="badge bg-primary me-1">${label}: ${rangeDisplay}</span>`
          }
          
          processed.add(gteqKey)
          processed.add(lteqKey)
        }
      } else if (!isGteq && !isLteq) {
        // Regular filter (not part of a date range)
        const label = this.formatLabel(key)
        const formattedValue = this.formatValue(value)
        html += `<span class="badge bg-primary me-1">${label}: ${formattedValue}</span>`
        processed.add(key)
      }
    }
    
    html += `<a href="${this.buildClearUrl()}" class="btn btn-sm btn-outline-secondary ms-2">Clear filters</a>`
    container.innerHTML = html
  }

  // Format filter key to readable label
  formatLabel(key) {
    return key
      .replace(/_gteq$|_lteq$|_eq$|_cont$/, "")
      .split("_")
      .map(word => word.charAt(0).toUpperCase() + word.slice(1))
      .join(" ")
  }

  // Format filter value for display
  formatValue(value) {
    if (!value) return ""
    return value
  }

  // Build clear URL (go back to base path without filters)
  buildClearUrl() {
    const url = new URL(window.location)
    url.search = "" // Remove all query params
    return url.pathname
  }
}
