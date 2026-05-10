import { Controller } from "@hotwired/stimulus"
import { Chart, registerables } from "chart.js"
Chart.register(...registerables)

export default class extends Controller {
    static targets = ["outletsChart", "salesChart", "productionChart", "wasteChart"]
    static values = {
        outletsData: Object,
        salesData: Object,
        productionData: Object,
        wasteData: Object
    }

    connect() {
        this.renderCharts()
    }

    renderCharts() {
        if (this.hasOutletsChartTarget && this.outletsDataValue.chart) {
            this.renderLineChart(this.outletsChartTarget, "Outlets Acquired", this.outletsDataValue.chart, '#27ae60')
        }

        if (this.hasSalesChartTarget && this.salesDataValue.chart) {
            this.renderLineChart(this.salesChartTarget, "Items Sold", this.salesDataValue.chart, '#2980b9')
        }

        if (this.hasProductionChartTarget && this.productionDataValue.chart) {
            this.renderProductionChart(this.productionChartTarget, this.productionDataValue.chart)
        }

        if (this.hasWasteChartTarget && this.wasteDataValue.chart) {
            this.renderLineChart(this.wasteChartTarget, "Items Wasted", this.wasteDataValue.chart, '#c0392b')
        }
    }

    renderLineChart(canvas, label, dataMap, color) {
        new Chart(canvas, {
            type: 'line',
            data: {
                labels: Object.keys(dataMap),
                datasets: [{
                    label: label,
                    data: Object.values(dataMap),
                    borderColor: color,
                    tension: 0.1,
                    fill: false
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        display: false
                    }
                },
                scales: {
                    y: {
                        beginAtZero: true,
                        ticks: {
                            precision: 0
                        }
                    }
                }
            }
        })
    }

    renderProductionChart(canvas, dataMap) {
        const labels = Object.keys(dataMap)
        const realizationData = labels.map(key => dataMap[key].realization || 0)
        const rejectData = labels.map(key => dataMap[key].reject || 0)

        new Chart(canvas, {
            type: 'bar',
            data: {
                labels: labels,
                datasets: [
                    {
                        label: 'Realization',
                        data: realizationData,
                        backgroundColor: '#27ae60'
                    },
                    {
                        label: 'Reject',
                        data: rejectData,
                        backgroundColor: '#c0392b'
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                scales: {
                    y: {
                        beginAtZero: true
                    }
                }
            }
        })
    }
}
