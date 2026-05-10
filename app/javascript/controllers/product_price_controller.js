import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["productId", "unitPrice", "search", "priceDisplay"]
    static values = { url: String }

    connect() {
        this.lastProductId = this.productIdTarget.value
        this.calculateLabel = this.hasUnitPriceTarget ? (this.unitPriceTarget.labels?.[0]?.innerText || "Unit Price") : ""
    }

    handleProductChange() {
        const selectedValue = this.searchTarget.value
        if (selectedValue === "") {
            this.productIdTarget.value = ""
            if (this.hasUnitPriceTarget) this.unitPriceTarget.value = ""
            if (this.hasPriceDisplayTarget) this.priceDisplayTarget.innerHTML = ""
            this.lastProductId = null
            return
        }

        const datalistId = this.searchTarget.getAttribute('list')
        const datalist = document.getElementById(datalistId)
        if (!datalist) return

        const option = Array.from(datalist.options).find(opt => opt.value === selectedValue)

        if (option) {
            const productId = option.dataset.id
            const price = option.dataset.price

            if (productId && productId !== this.lastProductId) {
                this.productIdTarget.value = productId
                this.lastProductId = productId

                // Set price directly from datalist instead of fetching
                if (price !== undefined && this.hasUnitPriceTarget) {
                    this.unitPriceTarget.value = price
                    this.unitPriceTarget.classList.add('is-valid')
                    setTimeout(() => this.unitPriceTarget.classList.remove('is-valid'), 2000)
                }

                if (price !== undefined && this.hasPriceDisplayTarget) {
                    const formattedPrice = Number(price).toLocaleString('id-ID')
                    this.priceDisplayTarget.innerHTML = `<i class="bi bi-tag-fill text-success"></i> Harga: <strong>Rp ${formattedPrice}</strong>`
                }
            }
        }
    }

    fetchPrice(productId) {
        if (!this.hasUrlValue) return

        const url = new URL(this.urlValue, window.location.origin)
        url.searchParams.set('product_id', productId)

        // Visual feedback: show loading
        if (this.hasUnitPriceTarget) this.unitPriceTarget.placeholder = "Loading..."
        if (this.hasPriceDisplayTarget) this.priceDisplayTarget.innerHTML = '<i class="bi bi-hourglass-split"></i> Mengambil harga...'

        fetch(url)
            .then(response => {
                if (!response.ok) throw new Error("Price not found")
                return response.json()
            })
            .then(data => {
                if (data.success && data.price !== undefined) {
                    if (this.hasUnitPriceTarget) {
                        this.unitPriceTarget.value = data.price
                        this.unitPriceTarget.placeholder = "0.00"

                        // Flash success
                        this.unitPriceTarget.classList.add('is-valid')
                        setTimeout(() => this.unitPriceTarget.classList.remove('is-valid'), 2000)
                    }

                    if (this.hasPriceDisplayTarget) {
                        const formattedPrice = Number(data.price).toLocaleString('id-ID')
                        this.priceDisplayTarget.innerHTML = `<i class="bi bi-tag-fill text-success"></i> Harga: <strong>Rp ${formattedPrice}</strong>`
                    }
                }
            })
            .catch(error => {
                console.error("Error fetching price:", error)
                if (this.hasUnitPriceTarget) {
                    this.unitPriceTarget.placeholder = "0.00"
                    this.unitPriceTarget.classList.add('is-invalid')
                    setTimeout(() => this.unitPriceTarget.classList.remove('is-invalid'), 2000)
                }
                if (this.hasPriceDisplayTarget) {
                    this.priceDisplayTarget.innerHTML = '<i class="bi bi-x-circle text-danger"></i> Gagal mengambil harga'
                }
            })
    }
}
