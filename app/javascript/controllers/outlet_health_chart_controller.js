import { Controller } from "@hotwired/stimulus"
import { Chart, registerables } from "chart.js"
Chart.register(...registerables)

export default class extends Controller {
    static targets = ["chart"]
    static values = {
        chartData: Object
    }

    connect() {
        if (this.hasChartTarget && this.chartDataValue) {
            this.renderChart()
        }
    }

    renderChart() {
        const data = this.chartDataValue
        new Chart(this.chartTarget, {
            type: 'doughnut',
            data: {
                labels: data.labels,
                datasets: [{
                    data: data.values,
                    backgroundColor: data.colors || [
                        '#27ae60', '#2ecc71', '#f39c12',
                        '#e67e22', '#e74c3c', '#bdc3c7'
                    ],
                    borderWidth: 2,
                    borderColor: '#ffffff'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '55%',
                plugins: {
                    tooltip: {
                        callbacks: {
                            label: (context) => {
                                const total = context.dataset.data.reduce((a, b) => a + b, 0)
                                const pct = total > 0 ? ((context.raw / total) * 100).toFixed(1) : 0
                                return `${context.label}: ${context.raw} gerai (${pct}%)`
                            }
                        }
                    },
                    legend: {
                        position: 'bottom',
                        labels: {
                            padding: 16,
                            usePointStyle: true,
                            pointStyle: 'circle'
                        }
                    }
                }
            }
        })
    }
}
