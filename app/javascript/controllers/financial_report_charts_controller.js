import { Controller } from "@hotwired/stimulus"
import { Chart, registerables } from "chart.js"
Chart.register(...registerables)

export default class extends Controller {
    static targets = ["chart"]
    static values = {
        chartType: String,
        chartData: Object,
        color: { type: String, default: "#27ae60" }
    }

    connect() {
        if (this.hasChartTarget && this.chartDataValue) {
            this.renderChart()
        }
    }

    renderChart() {
        switch (this.chartTypeValue) {
            case "line":
                this.renderLineChart()
                break
            case "stacked_bar":
                this.renderStackedBarChart()
                break
            case "daily_cash":
                this.renderDailyCashChart()
                break
            case "profit_loss":
                this.renderProfitLossChart()
                break
            case "doughnut":
                this.renderDoughnutChart()
                break
            default:
                this.renderLineChart()
        }
    }

    renderLineChart() {
        const data = this.chartDataValue
        new Chart(this.chartTarget, {
            type: 'line',
            data: {
                labels: Object.keys(data),
                datasets: [{
                    label: 'Nilai',
                    data: Object.values(data),
                    borderColor: this.colorValue,
                    backgroundColor: this.colorValue + '20',
                    tension: 0.3,
                    fill: true
                }]
            },
            options: this.lineOptions()
        })
    }

    renderStackedBarChart() {
        const data = this.chartDataValue
        new Chart(this.chartTarget, {
            type: 'bar',
            data: {
                labels: data.labels,
                datasets: [
                    {
                        label: 'Gerai',
                        data: data.outlet,
                        backgroundColor: '#f39c12'
                    },
                    {
                        label: 'Tenant',
                        data: data.tenant,
                        backgroundColor: '#3498db'
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                scales: {
                    x: { stacked: true },
                    y: {
                        stacked: true,
                        beginAtZero: true,
                        ticks: {
                            callback: (value) => this.formatCurrency(value)
                        }
                    }
                },
                plugins: {
                    tooltip: {
                        callbacks: {
                            label: (context) => `${context.dataset.label}: ${this.formatCurrency(context.raw)}`
                        }
                    }
                }
            }
        })
    }

    renderDailyCashChart() {
        const data = this.chartDataValue
        const labels = Object.keys(data)
        const cashData = labels.map(k => data[k].cash || 0)
        const transferData = labels.map(k => data[k].transfer || 0)

        new Chart(this.chartTarget, {
            type: 'bar',
            data: {
                labels: labels,
                datasets: [
                    {
                        label: 'Tunai',
                        data: cashData,
                        backgroundColor: '#27ae60'
                    },
                    {
                        label: 'Transfer',
                        data: transferData,
                        backgroundColor: '#3498db'
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                scales: {
                    x: { stacked: true },
                    y: {
                        stacked: true,
                        beginAtZero: true,
                        ticks: {
                            callback: (value) => this.formatCurrency(value)
                        }
                    }
                },
                plugins: {
                    tooltip: {
                        callbacks: {
                            label: (context) => `${context.dataset.label}: ${this.formatCurrency(context.raw)}`
                        }
                    }
                }
            }
        })
    }

    renderProfitLossChart() {
        const data = this.chartDataValue
        const labels = Object.keys(data)
        const revenueData = labels.map(k => data[k].revenue || 0)
        const cogsData = labels.map(k => data[k].cogs || 0)
        const profitData = labels.map(k => data[k].profit || 0)

        new Chart(this.chartTarget, {
            type: 'bar',
            data: {
                labels: labels,
                datasets: [
                    {
                        label: 'Pendapatan',
                        data: revenueData,
                        backgroundColor: '#27ae60',
                        order: 2
                    },
                    {
                        label: 'HPP',
                        data: cogsData,
                        backgroundColor: '#e74c3c',
                        order: 2
                    },
                    {
                        label: 'Laba',
                        data: profitData,
                        type: 'line',
                        borderColor: '#2980b9',
                        backgroundColor: 'transparent',
                        tension: 0.3,
                        order: 1
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                scales: {
                    y: {
                        beginAtZero: true,
                        ticks: {
                            callback: (value) => this.formatCurrency(value)
                        }
                    }
                },
                plugins: {
                    tooltip: {
                        callbacks: {
                            label: (context) => `${context.dataset.label}: ${this.formatCurrency(context.raw)}`
                        }
                    }
                }
            }
        })
    }

    renderDoughnutChart() {
        const data = this.chartDataValue
        new Chart(this.chartTarget, {
            type: 'doughnut',
            data: {
                labels: data.labels,
                datasets: [{
                    data: data.values,
                    backgroundColor: ['#27ae60', '#f39c12', '#3498db'],
                    borderWidth: 2
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    tooltip: {
                        callbacks: {
                            label: (context) => `${context.label}: ${this.formatCurrency(context.raw)}`
                        }
                    },
                    legend: {
                        position: 'bottom'
                    }
                }
            }
        })
    }

    lineOptions() {
        return {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: { display: false },
                tooltip: {
                    callbacks: {
                        label: (context) => this.formatCurrency(context.raw)
                    }
                }
            },
            scales: {
                y: {
                    beginAtZero: true,
                    ticks: {
                        callback: (value) => this.formatCurrency(value)
                    }
                }
            }
        }
    }

    formatCurrency(value) {
        if (value >= 1_000_000_000) {
            return `Rp ${(value / 1_000_000_000).toFixed(1)}M`
        } else if (value >= 1_000_000) {
            return `Rp ${(value / 1_000_000).toFixed(1)}Jt`
        } else if (value >= 1_000) {
            return `Rp ${(value / 1_000).toFixed(0)}Rb`
        }
        return `Rp ${value}`
    }
}
