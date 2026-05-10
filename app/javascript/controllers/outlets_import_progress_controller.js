import { Controller } from "@hotwired/stimulus"
import consumer from "channels/consumer"

export default class extends Controller {
  static values = {
    jobId: String,
    progressUrl: String,
    autoHideMs: Number
  }

  connect() {
    this.bar = this.element.querySelector(".progress-bar")
    this.text = this.element.querySelector("[data-progress-text]")
    this.errors = this.element.querySelector("[data-progress-errors]")
    this.hideTimerId = null
    this.pollTimerId = null

    this.subscription = consumer.subscriptions.create(
      { channel: "TenantOutletsImportProgressChannel" },
      { received: (data) => this.handleReceived(data) }
    )

    this.fetchInitialProgress()
    this.startPolling()
  }

  disconnect() {
    if (this.subscription) {
      consumer.subscriptions.remove(this.subscription)
    }

    if (this.hideTimerId) {
      clearTimeout(this.hideTimerId)
      this.hideTimerId = null
    }

    this.stopPolling()
  }

  fetchInitialProgress() {
    if (!this.jobIdValue || !this.progressUrlValue) return

    fetch(`${this.progressUrlValue}?job_id=${encodeURIComponent(this.jobIdValue)}`, {
      headers: { "Accept": "application/json" }
    })
      .then((response) => response.json())
      .then((data) => {
        if (!data || data.status === "not_found") return
        this.handleReceived(data)
      })
      .catch(() => {
      })
  }

  handleReceived(data) {
    if (!data) return

    if (data.job_id && this.jobIdValue && data.job_id !== this.jobIdValue) return
    if (!this.jobIdValue && data.job_id) this.jobIdValue = data.job_id

    this.element.classList.remove("d-none")

    const total = data.total || 0
    const processed = data.processed || 0
    const percent = total > 0 ? Math.min(100, Math.round((processed / total) * 100)) : 0

    this.bar.style.width = `${percent}%`
    this.text.textContent = this.buildStatusText(data.status, percent, processed, total, data.message)

    if (Array.isArray(data.errors) && data.errors.length > 0) {
      this.errors.textContent = data.errors.join(" | ")
    }

    if (data.status === "failed") {
      this.bar.classList.add("bg-danger")
    }

    if (data.status === "finished" || data.status === "failed") {
      this.stopPolling()
      this.scheduleAutoHide()
    }
  }

  buildStatusText(status, percent, processed, total, message) {
    if (status === "queued") {
      return "Impor CSV sedang menunggu antrian..."
    }

    if (status === "failed") {
      return message || "Impor CSV gagal."
    }

    if (status === "finished") {
      return `Selesai: ${percent}% (${processed}/${total})`
    }

    return `Progres: ${percent}% (${processed}/${total})`
  }

  scheduleAutoHide() {
    const delay = this.autoHideMsValue || 8000

    if (this.hideTimerId) {
      clearTimeout(this.hideTimerId)
    }

    this.hideTimerId = setTimeout(() => {
      this.element.classList.add("d-none")
      this.hideTimerId = null
    }, delay)
  }

  startPolling() {
    if (this.pollTimerId) return
    if (!this.progressUrlValue) return

    this.pollTimerId = setInterval(() => {
      this.fetchInitialProgress()
    }, 2000)
  }

  stopPolling() {
    if (!this.pollTimerId) return

    clearInterval(this.pollTimerId)
    this.pollTimerId = null
  }
}
