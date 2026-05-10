import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "rows",
    "template",
    "debitTotal",
    "creditTotal",
    "balanceBadge",
    "errorBox",
    "submitButton"
  ]

  connect() {
    this.refresh()
  }

  addRow(event) {
    event.preventDefault()

    const html = this.templateTarget.innerHTML.trim()
    this.rowsTarget.insertAdjacentHTML("beforeend", html)
    this.refresh()
  }

  onAmountInput(event) {
    const input = event.currentTarget
    const row = input.closest("tr")
    if (!row) {
      this.refresh()
      return
    }

    const role = input.dataset.manualJournalFormRole
    const hasValue = input.value.trim() !== "" && parseFloat(input.value) > 0

    if (hasValue) {
      if (role === "debit") {
        const creditInput = row.querySelector("[data-manual-journal-form-role='credit']")
        if (creditInput) creditInput.value = ""
      } else if (role === "credit") {
        const debitInput = row.querySelector("[data-manual-journal-form-role='debit']")
        if (debitInput) debitInput.value = ""
      }
    }

    this.refresh()
  }

  removeRow(event) {
    event.preventDefault()

    const row = event.currentTarget.closest("tr")
    if (!row) return

    if (this.rowCount() <= 2) {
      this.showError("Minimal harus ada 2 baris detail.")
      return
    }

    row.remove()
    this.refresh()
  }

  refresh() {
    const debit = this.sumValues("[data-manual-journal-form-role='debit']")
    const credit = this.sumValues("[data-manual-journal-form-role='credit']")

    this.debitTotalTarget.textContent = this.formatNumber(debit)
    this.creditTotalTarget.textContent = this.formatNumber(credit)

    if (Math.abs(debit - credit) < 0.0001 && debit > 0) {
      this.balanceBadgeTarget.textContent = "Seimbang"
      this.balanceBadgeTarget.classList.remove("bg-danger")
      this.balanceBadgeTarget.classList.add("bg-success")
      this.clearError()
      this.submitButtonTarget.disabled = false
    } else {
      this.balanceBadgeTarget.textContent = "Belum Seimbang"
      this.balanceBadgeTarget.classList.remove("bg-success")
      this.balanceBadgeTarget.classList.add("bg-danger")
      this.submitButtonTarget.disabled = true
    }

    this.updateRemoveButtonsState()
  }

  validateBeforeSubmit(event) {
    const debit = this.sumValues("[data-manual-journal-form-role='debit']")
    const credit = this.sumValues("[data-manual-journal-form-role='credit']")

    if (this.rowCount() < 2) {
      event.preventDefault()
      this.showError("Minimal harus ada 2 baris detail.")
      return
    }

    if (debit <= 0 || credit <= 0) {
      event.preventDefault()
      this.showError("Total debit dan kredit harus lebih besar dari 0.")
      return
    }

    if (Math.abs(debit - credit) >= 0.0001) {
      event.preventDefault()
      this.showError("Total debit dan kredit harus sama sebelum menyimpan.")
      return
    }

    this.clearError()
  }

  rowCount() {
    return this.rowsTarget.querySelectorAll("tr").length
  }

  updateRemoveButtonsState() {
    const disabled = this.rowCount() <= 2
    this.rowsTarget.querySelectorAll("[data-action*='manual-journal-form#removeRow']").forEach((button) => {
      button.disabled = disabled
    })
  }

  sumValues(selector) {
    return Array.from(this.rowsTarget.querySelectorAll(selector)).reduce((sum, input) => {
      const value = parseFloat(input.value)
      return sum + (Number.isNaN(value) ? 0 : value)
    }, 0)
  }

  formatNumber(value) {
    return new Intl.NumberFormat("id-ID", {
      minimumFractionDigits: 0,
      maximumFractionDigits: 2
    }).format(value)
  }

  showError(message) {
    this.errorBoxTarget.textContent = message
    this.errorBoxTarget.classList.remove("d-none")
  }

  clearError() {
    this.errorBoxTarget.textContent = ""
    this.errorBoxTarget.classList.add("d-none")
  }
}
