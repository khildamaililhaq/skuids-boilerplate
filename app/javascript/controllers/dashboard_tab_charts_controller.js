import { Controller } from "@hotwired/stimulus"
import { Chart, registerables } from "chart.js"
Chart.register(...registerables)

export default class extends Controller {
  static targets = ["quantityChart", "valueChart"]
  static values = {
    quantityData: Object,
    valueData: Object,
    quantityLabel: { type: String, default: "Jumlah Item" },
    valueLabel: { type: String, default: "Nilai (Rp)" },
    color: { type: String, default: "#2980b9" }
  }

  connect() {
    if (this.hasQuantityChartTarget && Object.keys(this.quantityDataValue).length) {
      this.renderQuantityChart()
    }
    if (this.hasValueChartTarget && Object.keys(this.valueDataValue).length) {
      this.renderValueChart()
    }
  }

  disconnect() {
    if (this._qChart) { this._qChart.destroy(); this._qChart = null }
    if (this._vChart) { this._vChart.destroy(); this._vChart = null }
  }

  renderQuantityChart() {
    const data   = this.quantityDataValue
    const labels = Object.keys(data)
    const values = Object.values(data)

    this._qChart = new Chart(this.quantityChartTarget, {
      type: "bar",
      data: {
        labels,
        datasets: [{
          label: this.quantityLabelValue,
          data: values,
          backgroundColor: this.colorValue + "99",
          borderColor: this.colorValue,
          borderWidth: 1
        }]
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            callbacks: {
              label: (ctx) => `${ctx.dataset.label}: ${this.formatNumber(ctx.raw)} item`
            }
          }
        },
        scales: {
          y: {
            beginAtZero: true,
            ticks: { precision: 0, callback: (v) => this.formatNumber(v) }
          }
        }
      }
    })
  }

  renderValueChart() {
    const data   = this.valueDataValue
    const labels = Object.keys(data)
    const values = Object.values(data)

    this._vChart = new Chart(this.valueChartTarget, {
      type: "line",
      data: {
        labels,
        datasets: [{
          label: this.valueLabelValue,
          data: values,
          borderColor: this.colorValue,
          backgroundColor: this.colorValue + "20",
          tension: 0.3,
          fill: true,
          pointRadius: 3
        }]
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            callbacks: {
              label: (ctx) => `${ctx.dataset.label}: ${this.formatCurrency(ctx.raw)}`
            }
          }
        },
        scales: {
          y: {
            beginAtZero: true,
            ticks: { callback: (v) => this.formatCurrency(v) }
          }
        }
      }
    })
  }

  formatNumber(value) {
    if (value >= 1_000_000) return `${(value / 1_000_000).toFixed(1)}Jt`
    if (value >= 1_000)     return `${(value / 1_000).toFixed(0)}Rb`
    return String(Math.round(value))
  }

  formatCurrency(value) {
    if (value >= 1_000_000_000) return `Rp ${(value / 1_000_000_000).toFixed(1)}M`
    if (value >= 1_000_000)     return `Rp ${(value / 1_000_000).toFixed(1)}Jt`
    if (value >= 1_000)         return `Rp ${(value / 1_000).toFixed(0)}Rb`
    return `Rp ${value}`
  }
}
