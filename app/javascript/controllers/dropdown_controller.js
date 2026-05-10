import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["trigger", "menu"]
  static classes = ["active"]

  connect() {
    document.addEventListener('click', (e) => this.handleOutsideClick(e))
    document.addEventListener('keydown', (e) => this.handleKeyPress(e))
    
    // Close dropdown when a link inside is clicked
    this.menuTarget.addEventListener('click', (e) => {
      if (e.target.closest('a')) {
        setTimeout(() => this.close(), 100)
      }
    })
  }

  toggle(event) {
    event.preventDefault()
    event.stopPropagation()
    
    const isOpen = this.menuTarget.classList.contains('show')
    if (isOpen) {
      this.close()
    } else {
      this.open()
    }
  }

  open() {
    this.triggerTarget.classList.add('show')
    this.triggerTarget.setAttribute('aria-expanded', 'true')
    this.menuTarget.classList.add('show')
  }

  close() {
    this.triggerTarget.classList.remove('show')
    this.triggerTarget.setAttribute('aria-expanded', 'false')
    this.menuTarget.classList.remove('show')
  }

  handleOutsideClick(event) {
    if (!this.element.contains(event.target)) {
      this.close()
    }
  }

  handleKeyPress(event) {
    if (event.key === 'Escape' && this.menuTarget.classList.contains('show')) {
      this.close()
      this.triggerTarget.focus()
    }
  }

  disconnect() {
    document.removeEventListener('click', (e) => this.handleOutsideClick(e))
    document.removeEventListener('keydown', (e) => this.handleKeyPress(e))
  }
}

