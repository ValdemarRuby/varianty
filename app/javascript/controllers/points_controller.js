import { Controller } from "@hotwired/stimulus"

// Host's score correction: puts the exact change into the confirmation question.
export default class extends Controller {
  static targets = ["amount"]
  static values = { name: String }

  // Runs on click, before the form is submitted and Turbo asks the question.
  prepare({ currentTarget: button }) {
    const amount = this.amountTarget.value
    button.dataset.turboConfirm = button.value === "add"
      ? `Додати ${amount} б. гравцю ${this.nameValue}?`
      : `Відняти ${amount} б. у гравця ${this.nameValue}?`
  }

  close(event) {
    if (!event.detail.success) return
    this.amountTarget.value = 1
    this.element.open = false
  }
}
