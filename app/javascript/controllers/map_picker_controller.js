import { Controller } from "@hotwired/stimulus"
import L from "leaflet"

export default class extends Controller {
  static targets = ["map", "latInput", "longInput"]
  static values = {
    lat: Number,
    long: Number,
    allowManual: Boolean
  }

  connect() {
    this.handleManualInput = this.handleManualInput.bind(this)
    this.initializeMap()

    if (this.allowManualValue) {
      this.latInputTarget.addEventListener("input", this.handleManualInput)
      this.longInputTarget.addEventListener("input", this.handleManualInput)
    }
  }

  initializeMap() {
    const lat = this.latValue || -6.200000
    const long = this.longValue || 106.816666

    // Initialize map
    this.map = L.map(this.mapTarget).setView([lat, long], 13)

    // Add OpenStreetMap tiles
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '© OpenStreetMap contributors',
      maxZoom: 19
    }).addTo(this.map)

    // Add draggable marker
    this.marker = L.marker([lat, long], {
      draggable: true
    }).addTo(this.map)

    // Update coordinates on marker drag
    this.marker.on('dragend', () => {
      const position = this.marker.getLatLng()
      this.updateCoordinates(position.lat, position.lng)
    })

    // Update marker on map click
    this.map.on('click', (e) => {
      const { lat, lng } = e.latlng
      this.marker.setLatLng([lat, lng])
      this.updateCoordinates(lat, lng)
    })

    // Set initial values
    this.updateCoordinates(lat, long)
  }

  updateCoordinates(lat, lng) {
    this.latInputTarget.value = lat.toFixed(6)
    this.longInputTarget.value = lng.toFixed(6)
  }

  handleManualInput() {
    if (!this.allowManualValue || !this.map || !this.marker) return

    const lat = parseFloat(this.latInputTarget.value)
    const lng = parseFloat(this.longInputTarget.value)

    if (!Number.isFinite(lat) || !Number.isFinite(lng)) return
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return

    this.marker.setLatLng([lat, lng])
    this.map.setView([lat, lng])
  }

  disconnect() {
    if (this.allowManualValue) {
      this.latInputTarget.removeEventListener("input", this.handleManualInput)
      this.longInputTarget.removeEventListener("input", this.handleManualInput)
    }

    if (this.map) {
      this.map.remove()
    }
  }
}
