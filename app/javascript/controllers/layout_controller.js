import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["sidebar", "overlay"]

    connect() {
        // Check if we need to close sidebar on navigation (mobile)
        document.addEventListener("turbo:visit", this.closeSidebarOnMobile.bind(this))
    }

    disconnect() {
        document.removeEventListener("turbo:visit", this.closeSidebarOnMobile.bind(this))
    }

    toggleSidebar() {
        this.sidebarTarget.classList.toggle("open")
        this.overlayTarget.classList.toggle("d-none")
        document.body.classList.toggle("sidebar-open")
    }

    closeSidebar() {
        this.sidebarTarget.classList.remove("open")
        this.overlayTarget.classList.add("d-none")
        document.body.classList.remove("sidebar-open")
    }

    closeSidebarOnMobile() {
        if (window.innerWidth < 1200) { // Bootstrap xl breakpoint
            this.closeSidebar()
        }
    }
}
