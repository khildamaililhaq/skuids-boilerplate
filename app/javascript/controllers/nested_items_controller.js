import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tbody"]
  static values = { association: String }

  connect() {
    console.log('Nested items controller connected')
    this.boundHandleFieldChange = this.handleFieldChange.bind(this)
    document.addEventListener('change', this.boundHandleFieldChange)
    this.setupPriceOverrideTracking()
  }

  disconnect() {
    document.removeEventListener('change', this.boundHandleFieldChange)
  }

  addRow(event) {
    event.preventDefault()
    console.log('Add row clicked')
    const button = event.currentTarget
    const association = button.dataset.association
    console.log('Association:', association)
    
    // Find the parent section containing both the table and button
    const section = button.closest('.nested-attributes-section')
    console.log('Section found:', section)
    if (!section) {
      console.error('Could not find nested-attributes-section')
      return
    }
    
    // Generate unique index
    const timestamp = Date.now()

    // Determine which layout is visible (desktop table vs mobile cards)
    // Only clone the template for the visible layout to avoid duplicate
    // name attributes causing empty values to override filled ones.

    // Desktop: clone table row template
    const tbody = section.querySelector('tbody[data-association]')
    const desktopTable = tbody?.closest('.d-none.d-md-block')
    const isDesktopVisible = desktopTable && window.getComputedStyle(desktopTable).display !== 'none'

    // Mobile: clone card template
    const mobileContainer = section.querySelector(`[data-nested-mobile="${association}"]`)
    const isMobileVisible = mobileContainer && window.getComputedStyle(mobileContainer).display !== 'none'

    if (tbody && isDesktopVisible) {
      const templateRow = tbody.querySelector(`.nested-item-template[data-association="${association}"]`)
      if (templateRow) {
        const newRow = templateRow.cloneNode(true)
        this.activateClonedRow(newRow, timestamp)
        templateRow.parentNode.insertBefore(newRow, templateRow)
        this.initializeRow(newRow)
      }
    }

    if (mobileContainer && isMobileVisible) {
      const mobileTemplate = mobileContainer.querySelector(`.nested-item-template[data-association="${association}"]`)
      if (mobileTemplate) {
        const newCard = mobileTemplate.cloneNode(true)
        this.activateClonedRow(newCard, timestamp)
        mobileTemplate.parentNode.insertBefore(newCard, mobileTemplate)
        this.initializeRow(newCard)
      }
    }

    console.log('New row added')
  }

  removeRow(event) {
    event.preventDefault()
    event.stopPropagation()
    console.log('Remove row clicked')
    const button = event.currentTarget
    // Support both table rows (tr) and card rows (.nested-item-card)
    const row = button.closest('tr.nested-item-row') || button.closest('.nested-item-card.nested-item-row')
    
    if (!row) {
      console.error('Could not find row')
      return
    }
    
    if (row.classList.contains('nested-item-template')) {
      console.log('Template row, skipping')
      return
    }

    // Find the sibling row (desktop ↔ mobile) with same data-index
    const section = row.closest('.nested-attributes-section')
    const index = row.dataset.index
    let siblingRow = null
    if (section && index) {
      const allRows = section.querySelectorAll(`.nested-item-row[data-index="${index}"]`)
      allRows.forEach(r => { if (r !== row) siblingRow = r })
    }
    
    // Process both this row and its sibling
    ;[row, siblingRow].filter(Boolean).forEach(r => {
      const allInputs = r.querySelectorAll('input')
      let destroyInput = null
      let idInput = null
      
      allInputs.forEach(input => {
        const name = input.name || ''
        if (name.endsWith('[_destroy]')) {
          destroyInput = input
        }
        if (name.match(/\[\d+\]\[id\]$/)) {
          idInput = input
        }
      })
      
      const hasPersistedId = idInput && idInput.value && idInput.value.trim() !== ''
      
      if (hasPersistedId && destroyInput) {
        destroyInput.value = '1'
        r.style.opacity = '0.5'
        r.style.textDecoration = 'line-through'
        r.style.pointerEvents = 'none'
        allInputs.forEach(input => {
          const name = input.name || ''
          if (!name.endsWith('[_destroy]') && !name.match(/\[\d+\]\[id\]$/)) {
            input.disabled = true
          }
        })
      } else {
        r.remove()
      }
    })
  }

  calculateTotal(event) {
    const row = event.target.closest('.nested-item-row')
    if (!row) return
    
    const quantityInput = row.querySelector('input[name*="quantity"]')
    const priceInput = row.querySelector('input[name*="unit_price"]')
    const totalInput = row.querySelector('input[name*="total_price"]')
    
    if (quantityInput && priceInput && totalInput) {
      const quantity = parseFloat(quantityInput.value) || 0
      const price = parseFloat(priceInput.value) || 0
      totalInput.value = (quantity * price).toFixed(2)
    }
  }

  // Convert a cloned template row into a live submittable row:
  // Template inputs use data-template-name instead of name to prevent submission.
  // This method moves data-template-name → name and replaces NEW_RECORD with unique index.
  activateClonedRow(row, timestamp) {
    row.querySelectorAll('input, select').forEach(input => {
      const templateName = input.dataset.templateName
      if (templateName) {
        input.name = templateName.replace(/\[NEW_RECORD\]/g, `[${timestamp}]`)
        delete input.dataset.templateName
      } else if (input.name) {
        // Fallback for existing rows that may still use name directly
        input.name = input.name.replace(/\[NEW_RECORD\]/g, `[${timestamp}]`)
      }
      if (input.type !== 'hidden') {
        input.value = ''
      }
      // Ensure inputs are enabled (in case disabled was set)
      input.disabled = false
    })
    row.dataset.index = timestamp
    row.classList.remove('nested-item-template')
    row.style.display = ''
  }

  initializeRow(row) {
    // Calculate total for new row
    const quantityInput = row.querySelector('input[name*="quantity"]')
    const priceInput = row.querySelector('input[name*="unit_price"]')
    
    if (quantityInput && priceInput) {
      priceInput.addEventListener('change', (e) => this.calculateTotal(e))
      quantityInput.addEventListener('change', (e) => this.calculateTotal(e))
    }

    this.attachPriceOverrideTracking(priceInput)
  }

  setupPriceOverrideTracking() {
    const priceInputs = this.element.querySelectorAll('input[name*="unit_price"]')
    priceInputs.forEach((input) => this.attachPriceOverrideTracking(input))
  }

  attachPriceOverrideTracking(input) {
    if (!input || input.dataset.overrideTracked === 'true') return

    input.addEventListener('input', (event) => {
      if (event.isTrusted) {
        input.dataset.manualOverride = 'true'
        input.dataset.autoFilled = 'false'
      }
    })

    input.dataset.overrideTracked = 'true'
  }

  handleFieldChange(event) {
    if (!this.isRawMaterialPurchaseOrderForm()) return

    const target = event.target

    if (this.isSupplierField(target)) {
      this.applyDefaultPricesToAllRows()
      return
    }

    if (!this.element.contains(target)) return

    if (this.isRawMaterialField(target)) {
      const row = target.closest('.nested-item-row')
      this.applyDefaultPriceForRow(row)
    }
  }

  isRawMaterialPurchaseOrderForm() {
    return !!document.querySelector('input[name="raw_material_purchase_order[vendor_id]"]')
  }

  isSupplierField(field) {
    return field?.name === 'raw_material_purchase_order[vendor_id]'
  }

  isRawMaterialField(field) {
    return field?.name?.includes('[items_attributes]') && field?.name?.endsWith('[item_id]')
  }

  applyDefaultPricesToAllRows() {
    const rows = this.element.querySelectorAll('.nested-item-row:not(.nested-item-template)')
    rows.forEach((row) => this.applyDefaultPriceForRow(row))
  }

  async applyDefaultPriceForRow(row) {
    if (!row) return

    const supplierId = this.currentSupplierId()
    const rawMaterialInput = row.querySelector('input[name*="[item_id]"]')
    const priceInput = row.querySelector('input[name*="unit_price"]')

    if (!supplierId || !rawMaterialInput?.value || !priceInput) return
    if (!this.canAutoFillPrice(priceInput)) return

    const defaultPrice = await this.fetchDefaultPrice(supplierId, rawMaterialInput.value)
    if (defaultPrice == null) return

    priceInput.dataset.autoFilled = 'true'
    priceInput.value = `${defaultPrice}`
    priceInput.dispatchEvent(new Event('input', { bubbles: true }))
    priceInput.dispatchEvent(new Event('change', { bubbles: true }))
  }

  currentSupplierId() {
    const supplierInput = document.querySelector('input[name="raw_material_purchase_order[vendor_id]"]')
    return supplierInput?.value
  }

  canAutoFillPrice(priceInput) {
    if (!priceInput.value || priceInput.value.trim() === '') return true

    // Keep user-entered values untouched after manual edits.
    return priceInput.dataset.autoFilled === 'true' && priceInput.dataset.manualOverride !== 'true'
  }

  async fetchDefaultPrice(supplierId, rawMaterialId) {
    try {
      const url = new URL('/tenant/autocompletes/supplier_raw_material_price', window.location.origin)
      url.searchParams.set('supplier_id', supplierId)
      url.searchParams.set('raw_material_id', rawMaterialId)

      const response = await fetch(url.toString(), {
        headers: { Accept: 'application/json' }
      })
      if (!response.ok) return null

      const data = await response.json()
      return data.default_price
    } catch (error) {
      console.error('Supplier raw material price lookup failed:', error)
      return null
    }
  }
}
