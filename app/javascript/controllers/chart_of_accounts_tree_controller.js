import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  expandAll() {
    this.collapseElements.forEach((element) => {
      this.bootstrapCollapseFor(element).show()
      this.setToggleIconExpanded(element.id, true)
    })
  }

  collapseAll() {
    this.collapseElements.forEach((element) => {
      this.bootstrapCollapseFor(element).hide()
      this.setToggleIconExpanded(element.id, false)
    })
  }

  toggleSection(event) {
    const button = event.currentTarget
    const collapseId = event.params.collapseId
    const collapseElement = document.getElementById(collapseId)
    const icon = button.querySelector("i")

    if (!collapseElement || !icon) return

    event.preventDefault()
    event.stopPropagation()

    const collapse = this.bootstrapCollapseFor(collapseElement)
    const isExpanded = button.getAttribute("aria-expanded") === "true"

    if (isExpanded) {
      collapse.hide()
      button.setAttribute("aria-expanded", "false")
      icon.classList.remove("fa-chevron-up")
      icon.classList.add("fa-chevron-down")
    } else {
      collapse.show()
      button.setAttribute("aria-expanded", "true")
      icon.classList.add("fa-chevron-up")
      icon.classList.remove("fa-chevron-down")
    }
  }

  get collapseElements() {
    return this.element.querySelectorAll(".account-tree .collapse")
  }

  bootstrapCollapseFor(element) {
    if (window.bootstrap?.Collapse) {
      return window.bootstrap.Collapse.getOrCreateInstance(element, { toggle: false })
    }

    return {
      show: () => element.classList.add("show"),
      hide: () => element.classList.remove("show")
    }
  }

  setToggleIconExpanded(collapseId, expanded) {
    const button = this.element.querySelector(`[data-chart-of-accounts-tree-collapse-id-param="${collapseId}"]`)
    const icon = button?.querySelector("i")

    if (!icon || !button) return

    button.setAttribute("aria-expanded", expanded ? "true" : "false")

    icon.classList.toggle("fa-chevron-up", expanded)
    icon.classList.toggle("fa-chevron-down", !expanded)
  }
}