import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["template", "container"]

  add() {
    const uid = Date.now().toString()
    const content = this.templateTarget.innerHTML.replace(/NEW_RECORD/g, uid)
    this.containerTarget.insertAdjacentHTML("beforeend", content)
    this.dispatchLineItemsChanged()
  }

  remove(event) {
    const item = event.target.closest("[data-nested-form-target='item']")
    if (!item) return

    const destroyField = item.querySelector("input[name*='[_destroy]']")
    const idField = item.querySelector("input[name*='[id]']")

    if (idField && idField.value) {
      destroyField.value = "1"
      item.classList.add("hidden")
      this.dispatchLineItemsChanged()
      return
    }

    item.remove()
    this.dispatchLineItemsChanged()
  }

  dispatchLineItemsChanged() {
    this.element.dispatchEvent(new CustomEvent("invoice:line-items-changed", { bubbles: true }))
  }
}
