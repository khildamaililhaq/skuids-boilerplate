import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.skipNextFrameFlashData = false
    this._handleFrameLoad = this.handleFrameLoad.bind(this)
    this._handleBeforeFetchResponse = this.handleBeforeFetchResponse.bind(this)
    this._processNotifications = this.processNotifications.bind(this)

    document.addEventListener("turbo:frame-load", this._handleFrameLoad)
    document.addEventListener("turbo:before-fetch-response", this._handleBeforeFetchResponse)
    document.addEventListener("turbo:load", this._processNotifications)

    this.setupObserver()
    this.processNotifications()
  }

  disconnect() {
    document.removeEventListener("turbo:frame-load", this._handleFrameLoad)
    document.removeEventListener("turbo:before-fetch-response", this._handleBeforeFetchResponse)
    document.removeEventListener("turbo:load", this._processNotifications)
    if (this.observer) this.observer.disconnect()
  }

  handleFrameLoad(event) {
    if (event.target.id !== "main_content") return

    if (this.skipNextFrameFlashData) {
      this.skipNextFrameFlashData = false
    } else {
      this.processFrameFlashData(event.target)
    }

    this.processSnackbarEvents()
  }

  handleBeforeFetchResponse(event) {
    const headers = event.detail?.fetchResponse?.response?.headers
    if (!headers) return

    const notice = (headers.get("X-Snackbar-Notice") || "").trim()
    const alert = (headers.get("X-Snackbar-Alert") || "").trim()

    let shown = false

    if (notice) {
      this.showSnackbar("success", notice)
      shown = true
    }

    if (alert) {
      this.showSnackbar("danger", alert)
      shown = true
    }

    if (shown) this.skipNextFrameFlashData = true
  }

  setupObserver() {
    if (this.observer) this.observer.disconnect()

    this.observer = new MutationObserver(() => {
      this.processNotifications()
    })

    this.observer.observe(document.body, {
      childList: true,
      subtree: true
    })
  }

  processFlashStore() {
    const flashEl = document.getElementById("flash")
    if (!flashEl) return

    const notice = (flashEl.dataset.flashNotice || "").trim()
    const alert = (flashEl.dataset.flashAlert || "").trim()
    if (!notice && !alert) return

    if (notice) this.showSnackbar("success", notice)
    if (alert) this.showSnackbar("danger", alert)

    flashEl.dataset.flashNotice = ""
    flashEl.dataset.flashAlert = ""
  }

  processFrameFlashData(frameElement) {
    const flashDataEl = frameElement.querySelector("#flash_data")
    if (!flashDataEl) return

    const notice = (flashDataEl.dataset.flashNotice || "").trim()
    const alert = (flashDataEl.dataset.flashAlert || "").trim()
    if (!notice && !alert) return

    if (notice) this.showSnackbar("success", notice)
    if (alert) this.showSnackbar("danger", alert)

    flashDataEl.dataset.flashNotice = ""
    flashDataEl.dataset.flashAlert = ""
  }

  processSnackbarEvents() {
    const eventsRoot = document.getElementById("snackbar_events")
    if (!eventsRoot) return

    const events = eventsRoot.querySelectorAll("[data-snackbar-event='true']")
    events.forEach((eventEl) => {
      const type = (eventEl.dataset.snackbarType || "danger").trim()
      const message = (eventEl.dataset.snackbarMessage || "").trim()
      if (message) this.showSnackbar(type, message)
      eventEl.remove()
    })
  }

  processNotifications() {
    this.processFlashStore()
    this.processSnackbarEvents()
  }

  showSnackbar(type, message) {
    if (window.AppSnackbar && typeof window.AppSnackbar.show === "function") {
      window.AppSnackbar.show(type, message)
      return
    }

    if (!window.__pendingSnackbars) window.__pendingSnackbars = []
    window.__pendingSnackbars.push({ type, message })
  }
}
