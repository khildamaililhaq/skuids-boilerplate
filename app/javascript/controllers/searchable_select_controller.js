import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["searchInput", "hiddenInput", "results", "resultsList", "spinner", "clearButton"]
  static values = {
    url: String,
    displayField: String,
    valueField: String,
    submitOnChange: { type: Boolean, default: false },
    dependentParam: String,
    dependentInputId: String,
    dependentMessage: String
  }

  connect() {
    this.timeout = null
    this.isLoading = false
    this.boundCloseResults = this.closeResults.bind(this)
    document.addEventListener("click", this.boundCloseResults)
    this.toggleClearButton()
  }

  disconnect() {
    document.removeEventListener("click", this.boundCloseResults)
  }

  search() {
    clearTimeout(this.timeout)
    
    const query = this.searchInputTarget.value.trim()
    
    if (query.length < 2) {
      this.hideResults()
      return
    }

    this.showLoading()
    
    this.timeout = setTimeout(() => {
      this.fetchResults(query)
    }, 300)
  }

  async fetchResults(query) {
    try {
      this.showLoading()
      const url = new URL(this.urlValue, window.location.origin)
      url.searchParams.set("term", query)

      if (this.hasDependentParamValue && this.hasDependentInputIdValue) {
        const dependentInput = document.getElementById(this.dependentInputIdValue)
        const dependentValue = dependentInput ? dependentInput.value.trim() : ""

        if (dependentValue) {
          url.searchParams.set(this.dependentParamValue, dependentValue)
        }
      }

      const response = await fetch(url, {
        headers: {
          "Accept": "application/json"
        }
      })

      if (!response.ok) throw new Error("Failed to fetch")

      const data = await response.json()
      this.displayResults(data)
    } catch (error) {
      console.error("Search error:", error)
      this.displayError()
    } finally {
      this.hideLoading()
    }
  }

  displayResults(items) {
    if (!items || items.length === 0) {
      this.resultsListTarget.innerHTML = `
        <li class="list-group-item text-center text-muted py-3">
          <i class="fas fa-inbox fa-2x mb-2 d-block"></i>
          No results found
        </li>
      `
      this.showResults()
      return
    }

    this.resultsListTarget.innerHTML = items.map((item, index) => {
      const displayValue = item[this.displayFieldValue]
      const idValue = item[this.valueFieldValue]
      
      return `
        <li class="list-group-item list-group-item-action p-0">
          <a href="#" 
             class="d-block px-3 py-2 text-decoration-none text-dark"
             data-value="${idValue}"
             data-text="${displayValue}"
             data-action="click->searchable-select#selectItem"
             style="transition: all 0.2s;">
            <i class="fas fa-check-circle text-success me-2" style="opacity: 0;"></i>
            ${displayValue}
          </a>
        </li>
      `
    }).join("")

    this.showResults()
  }

  displayError() {
    this.resultsListTarget.innerHTML = `
      <li class="list-group-item text-center text-danger py-3">
        <i class="fas fa-exclamation-triangle fa-2x mb-2 d-block"></i>
        Error loading results
      </li>
    `
    this.showResults()
  }

  selectItem(event) {
    event.preventDefault()
    
    const value = event.currentTarget.dataset.value
    const text = event.currentTarget.dataset.text

    this.hiddenInputTarget.value = value
    this.searchInputTarget.value = text
    this.searchInputTarget.classList.add('is-valid')
    this.searchInputTarget.classList.remove('is-invalid')
    
    this.showClearButton()
    this.hideResults()
    this.notifyValueChanged()
  }

  clear(event) {
    event.preventDefault()
    this.hiddenInputTarget.value = ''
    this.searchInputTarget.value = ''
    this.searchInputTarget.classList.remove('is-valid')
    this.searchInputTarget.focus()
    this.hideClearButton()
    this.notifyValueChanged()
  }

  showResults() {
    this.resultsTarget.style.display = "block"
  }

  hideResults() {
    this.resultsTarget.style.display = "none"
  }

  showLoading() {
    this.isLoading = true
    if (this.hasSpinnerTarget) {
      this.spinnerTarget.style.display = "flex"
    }
  }

  hideLoading() {
    this.isLoading = false
    if (this.hasSpinnerTarget) {
      this.spinnerTarget.style.display = "none"
    }
  }

  showClearButton() {
    if (this.hasClearButtonTarget) {
      this.clearButtonTarget.style.display = "block"
    }
  }

  hideClearButton() {
    if (this.hasClearButtonTarget) {
      this.clearButtonTarget.style.display = "none"
    }
  }

  toggleClearButton() {
    if (this.hiddenInputTarget.value) {
      this.showClearButton()
    } else {
      this.hideClearButton()
    }
  }

  notifyValueChanged() {
    this.toggleClearButton()

    if (this.submitOnChangeValue) {
      this.hiddenInputTarget.dispatchEvent(new Event('change', { bubbles: true }))
    }
  }

  handleBlur() {
    // Delay hiding to allow click events on results
    setTimeout(() => {
      this.hideResults()
    }, 200)
  }

  closeResults(event) {
    if (!this.element.contains(event.target)) {
      this.hideResults()
    }
  }
}
