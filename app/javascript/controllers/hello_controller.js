import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.element.textContent = "Hello World!"
    console.log("[HelloController] Connected to element:", this.element.tagName, this.element.id)
  }
}
