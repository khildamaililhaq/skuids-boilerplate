import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.maxVisible = 3
    this.defaultDuration = 4500
    this.activeSnackbars = []

    window.AppSnackbar = {
      show: (type, message, duration = this.defaultDuration) => {
        this.show(type, message, duration)
      }
    }

    const pending = window.__pendingSnackbars || []
    pending.forEach((payload) => {
      this.show(payload.type, payload.message, payload.duration || this.defaultDuration)
    })
    window.__pendingSnackbars = []
  }

  disconnect() {
    if (window.AppSnackbar) {
      delete window.AppSnackbar
    }
  }

  show(type, message, duration = this.defaultDuration) {
    const content = String(message || "").trim()
    if (!content) return

    if (this.activeSnackbars.length >= this.maxVisible) {
      const oldest = this.activeSnackbars.shift()
      if (oldest) oldest.remove()
    }

    const snackbar = document.createElement("div")
    snackbar.className = `app-snackbar app-snackbar-${this.normalizeType(type)}`
    snackbar.setAttribute("role", "status")

    const icon = document.createElement("i")
    icon.className = this.iconFor(type)
    icon.setAttribute("aria-hidden", "true")

    const text = document.createElement("span")
    text.className = "app-snackbar-message"
    text.textContent = content

    const closeButton = document.createElement("button")
    closeButton.type = "button"
    closeButton.className = "app-snackbar-close"
    closeButton.setAttribute("aria-label", "Tutup notifikasi")
    closeButton.innerHTML = "&times;"
    closeButton.addEventListener("click", () => this.close(snackbar))

    snackbar.appendChild(icon)
    snackbar.appendChild(text)
    snackbar.appendChild(closeButton)
    this.element.appendChild(snackbar)
    this.activeSnackbars.push(snackbar)

    window.setTimeout(() => this.close(snackbar), duration)
  }

  close(snackbar) {
    if (!snackbar || !snackbar.isConnected) return

    snackbar.classList.add("is-leaving")
    window.setTimeout(() => {
      snackbar.remove()
      this.activeSnackbars = this.activeSnackbars.filter((item) => item !== snackbar)
    }, 180)
  }

  normalizeType(type) {
    switch (String(type || "").toLowerCase()) {
      case "success":
      case "notice":
        return "success"
      case "warning":
        return "warning"
      case "info":
        return "info"
      default:
        return "danger"
    }
  }

  iconFor(type) {
    switch (this.normalizeType(type)) {
      case "success":
        return "fas fa-circle-check"
      case "warning":
        return "fas fa-triangle-exclamation"
      case "info":
        return "fas fa-circle-info"
      default:
        return "fas fa-circle-exclamation"
    }
  }
}
