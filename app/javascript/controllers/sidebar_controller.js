import { Controller } from "@hotwired/stimulus"

// Stimulus controller for sidebar active state management
// Submenu expand/collapse is handled natively by Bootstrap Collapse via data-bs-toggle
export default class extends Controller {
  static targets = ["parentMenu"]

  connect() {
    this.updateActiveStates()

    this._onNavigate = this.updateActiveStates.bind(this)
    document.addEventListener('turbo:load', this._onNavigate)
    document.addEventListener('turbo:frame-load', this._onNavigate)
  }

  disconnect() {
    document.removeEventListener('turbo:load', this._onNavigate)
    document.removeEventListener('turbo:frame-load', this._onNavigate)
  }

  updateActiveStates() {
    const currentPath = window.location.pathname

    // Remove all active classes first
    this.element.querySelectorAll('.nav-link').forEach(link => {
      link.classList.remove('active')
    })

    // First pass: find which collapse should stay open
    const activeCollapseIds = new Set()

    this.element.querySelectorAll('.nav-link[href]').forEach(link => {
      const href = link.getAttribute('href')
      if (href === '#' || !href) return

      if (this.isPathActive(currentPath, href)) {
        link.classList.add('active')

        const parentCollapse = link.closest('.collapse')
        if (parentCollapse) {
          activeCollapseIds.add(parentCollapse.id)

          // Mark parent menu link as active and sync aria
          const parentLink = this.element.querySelector(`[data-bs-target="#${parentCollapse.id}"]`)
          if (parentLink) {
            parentLink.classList.add('active')
            parentLink.setAttribute('aria-expanded', 'true')
          }
        }
      }
    })

    // Second pass: only collapse submenus that should NOT be open, expand those that should
    this.element.querySelectorAll('.collapse').forEach(collapseEl => {
      const shouldBeOpen = activeCollapseIds.has(collapseEl.id)
      const isOpen = collapseEl.classList.contains('show')

      if (shouldBeOpen && !isOpen) {
        try {
          const bsCollapse = bootstrap.Collapse.getOrCreateInstance(collapseEl, { toggle: false })
          bsCollapse.show()
        } catch(e) {
          collapseEl.classList.add('show')
        }
      } else if (!shouldBeOpen && isOpen) {
        try {
          const bsCollapse = bootstrap.Collapse.getOrCreateInstance(collapseEl, { toggle: false })
          bsCollapse.hide()
        } catch(e) {
          collapseEl.classList.remove('show')
        }
      }
    })

    // Sync aria-expanded for non-active parent links
    this.element.querySelectorAll('[data-bs-toggle="collapse"]').forEach(link => {
      const targetId = link.getAttribute('data-bs-target')?.replace('#', '')
      if (targetId && !activeCollapseIds.has(targetId)) {
        link.setAttribute('aria-expanded', 'false')
      }
    })
  }

  isPathActive(currentPath, linkPath) {
    if (currentPath === linkPath) return true
    const pathPattern = linkPath.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
    const regex = new RegExp(`^${pathPattern}(/|$)`)
    return regex.test(currentPath)
  }
}
