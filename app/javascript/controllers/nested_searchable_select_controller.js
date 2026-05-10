import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { 
    url: String,
    fieldName: String,
    inputName: String
  }

  connect() {
    this.searchTimeout = null
  }

  search(event) {
    const term = event.target.value
    if (term.length < 1) {
      this.hideResults()
      return
    }
    
    // Simple debounce - clear previous timeout
    clearTimeout(this.searchTimeout)
    this.searchTimeout = setTimeout(() => this.performSearch(term), 300)
  }

  performSearch(term) {
    const url = new URL(this.urlValue, window.location.origin)
    url.searchParams.set('term', term)

    fetch(url)
      .then(response => response.json())
      .then(data => this.displayResults(data))
      .catch(error => console.error('Search error:', error))
  }

  displayResults(results) {
    const resultsList = this.element.querySelector('.nested-select-results')
    resultsList.innerHTML = ''

    if (!results || results.length === 0) {
      resultsList.style.display = 'none'
      return
    }

    results.forEach(item => {
      const li = document.createElement('li')
      li.className = 'list-group-item list-group-item-action cursor-pointer'
      li.textContent = item.name
      li.dataset.value = item.id
      li.dataset.label = item.name
      li.style.cursor = 'pointer'
      li.addEventListener('click', () => this.selectItem(li))
      resultsList.appendChild(li)
    })

    resultsList.style.display = 'block'
  }

  selectItem(element) {
    const value = element.dataset.value
    const label = element.dataset.label

    // Set hidden input value
    const hiddenInput = this.element.querySelector('.nested-select-value')
    hiddenInput.value = value

    // Set display input text
    const displayInput = this.element.querySelector('.nested-select-input')
    displayInput.value = label

    this.hideResults()

    // Trigger change event for any listeners
    hiddenInput.dispatchEvent(new Event('change', { bubbles: true }))
  }

  hideResults() {
    const resultsList = this.element.querySelector('.nested-select-results')
    resultsList.style.display = 'none'
  }
}
