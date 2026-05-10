import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.stockPointInput = document.getElementById("product_stock_injection_stock_point_id")
    if (!this.stockPointInput) return

    this.boundHandleStockPointChange = this.handleStockPointChange.bind(this)
    this.stockPointInput.addEventListener("change", this.boundHandleStockPointChange)
  }

  disconnect() {
    if (!this.stockPointInput || !this.boundHandleStockPointChange) return

    this.stockPointInput.removeEventListener("change", this.boundHandleStockPointChange)
  }

  handleStockPointChange() {
    this.clearProductRows()
  }

  clearProductRows() {
    const rows = this.element.querySelectorAll(".nested-form-item")
    rows.forEach((row) => this.clearRow(row))
  }

  clearRow(row) {
    const selectContainer = row.querySelector("[data-controller~='searchable-select']")
    if (!selectContainer) return

    const hiddenInput = selectContainer.querySelector("[data-searchable-select-target='hiddenInput']")
    const searchInput = selectContainer.querySelector("[data-searchable-select-target='searchInput']")
    if (!hiddenInput || !searchInput) return

    if (!hiddenInput.name || !hiddenInput.name.includes("[items_attributes]") || !hiddenInput.name.endsWith("[item_id]")) {
      return
    }

    hiddenInput.value = ""
    searchInput.value = ""
    searchInput.classList.remove("is-valid")
    searchInput.classList.remove("is-invalid")

    const quantityInput = row.querySelector("input[name$='[quantity]']")
    if (quantityInput) quantityInput.value = ""

    const clearButton = selectContainer.querySelector("[data-searchable-select-target='clearButton']")
    if (clearButton) clearButton.style.display = "none"
  }
}
