import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["searchInput", "results", "resultsList", "spinner", "selectedContainer", "selectedItem", "hiddenInput"]
  static values = {
    url: String,
    displayField: String,
    valueField: String
  }

  connect() {
    this.debounceTimer = null
  }

  search(event) {
    const query = this.searchInputTarget.value.trim()
    
    if (query.length < 2) {
      this.resultsTarget.style.display = "none"
      return
    }

    clearTimeout(this.debounceTimer)
    this.debounceTimer = setTimeout(() => {
      this.performSearch(query)
    }, 300)
  }

  performSearch(query) {
    this.spinnerTarget.style.display = "flex"

    fetch(`${this.urlValue}?term=${encodeURIComponent(query)}`)
      .then(response => response.json())
      .then(data => {
        this.renderResults(data)
        this.resultsTarget.style.display = "block"
      })
      .catch(error => {
        console.error("Search error:", error)
        this.resultsTarget.style.display = "none"
      })
      .finally(() => {
        this.spinnerTarget.style.display = "none"
      })
  }

  renderResults(items) {
    const selectedIds = this.getSelectedIds()
    const html = items
      .filter(item => !selectedIds.includes(String(item.id)))
      .map(item => `
        <li class="list-group-item cursor-pointer hover-highlight" 
            data-action="click->searchable-checklist#selectItem"
            data-value="${item.id}"
            data-text="${item.name}">
          ${item.name}
        </li>
      `)
      .join("")

    this.resultsListTarget.innerHTML = html || '<li class="list-group-item text-muted">No results found</li>'
  }

  selectItem(event) {
    event.preventDefault()
    const value = event.currentTarget.dataset.value
    const text = event.currentTarget.dataset.text

    // Create badge element
    const badge = document.createElement("div")
    badge.className = "badge bg-primary d-flex align-items-center gap-2"
    badge.dataset.searchableChecklistTarget = "selectedItem"
    badge.dataset.value = value
    badge.innerHTML = `
      ${text}
      <button type="button" 
              class="btn-close btn-close-white" 
              data-action="click->searchable-checklist#removeItem"
              aria-label="Remove"></button>
      <input type="hidden" name="${this.getFieldName()}[]" value="${value}" data-searchable-checklist-target="hiddenInput">
    `

    this.selectedContainerTarget.querySelector(".d-flex").appendChild(badge)
    this.searchInputTarget.value = ""
    this.resultsTarget.style.display = "none"
  }

  removeItem(event) {
    event.preventDefault()
    const badge = event.currentTarget.closest("[data-searchable-checklist-target='selectedItem']")
    badge.remove()
  }

  showResults(event) {
    if (this.searchInputTarget.value.trim().length >= 2) {
      this.resultsTarget.style.display = "block"
    }
  }

  handleBlur(event) {
    setTimeout(() => {
      this.resultsTarget.style.display = "none"
    }, 200)
  }

  getSelectedIds() {
    return Array.from(this.selectedItemTargets).map(el => String(el.dataset.value))
  }

  getFieldName() {
    const hiddenInput = this.hiddenInputTargets[0]
    if (hiddenInput) {
      // Extract the base field name pattern like "sales_maintain[area_ids]"
      return hiddenInput.name.replace(/\[\]$/, "")
    }
    return "model[area_ids]"
  }
}
