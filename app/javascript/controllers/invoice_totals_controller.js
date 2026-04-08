import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "row",
    "quantity",
    "unitPrice",
    "taxPercent",
    "discountPercent",
    "lineTotal",
    "subtotal",
    "tax",
    "discount",
    "total"
  ]

  connect() {
    this.recalculate()
  }

  recalculate() {
    let subtotal = 0
    let tax = 0
    let discount = 0

    this.rowTargets.forEach((row) => {
      if (row.classList.contains("hidden")) return

      const destroyInput = row.querySelector("input[name*='[_destroy]']")
      if (destroyInput && destroyInput.value === "1") return

      const quantity = this.parseMoney(row.querySelector("[data-invoice-totals-target='quantity']")?.value)
      const unitPrice = this.parseMoney(row.querySelector("[data-invoice-totals-target='unitPrice']")?.value)
      const taxPercent = this.parseMoney(row.querySelector("[data-invoice-totals-target='taxPercent']")?.value)
      const discountPercent = this.parseMoney(row.querySelector("[data-invoice-totals-target='discountPercent']")?.value)
      const lineTotalInput = row.querySelector("[data-invoice-totals-target='lineTotal']")

      const base = this.roundMoney(quantity * unitPrice)
      const taxValue = this.roundMoney((base * taxPercent) / 100)
      const discountValue = this.roundMoney((base * discountPercent) / 100)
      const lineTotal = this.roundMoney(base + taxValue - discountValue)

      if (lineTotalInput) lineTotalInput.value = lineTotal.toFixed(2)

      subtotal += base
      tax += taxValue
      discount += discountValue
    })

    this.subtotalTarget.value = this.roundMoney(subtotal).toFixed(2)
    this.taxTarget.value = this.roundMoney(tax).toFixed(2)
    this.discountTarget.value = this.roundMoney(discount).toFixed(2)
    this.totalTarget.value = this.roundMoney(subtotal + tax - discount).toFixed(2)
  }

  parseMoney(value) {
    if (!value) return 0

    let text = String(value).trim()
    if (!text) return 0

    text = text.replace(/\s+/g, "")
    text = text.replace(/[^0-9,.-]/g, "")

    const lastComma = text.lastIndexOf(",")
    const lastDot = text.lastIndexOf(".")

    const decimalSeparator =
      lastComma === -1 && lastDot === -1
        ? null
        : (lastComma > lastDot ? "," : ".")

    if (decimalSeparator === ",") {
      text = text.replace(/\./g, "")
      text = text.replace(/,/g, ".")
    } else if (decimalSeparator === ".") {
      text = text.replace(/,/g, "")
    } else {
      text = text.replace(/[,.]/g, "")
    }

    const parsed = Number.parseFloat(text)
    return Number.isFinite(parsed) ? parsed : 0
  }

  roundMoney(value) {
    return Math.round((value + Number.EPSILON) * 100) / 100
  }
}
