import { Controller } from "@hotwired/stimulus"

// Shows a live preview of the selected/captured selfie before submit.
export default class extends Controller {
  static targets = ["input", "preview", "placeholder"]

  choose() {
    this.inputTarget.click()
  }

  changed() {
    const file = this.inputTarget.files && this.inputTarget.files[0]
    if (!file) return
    const url = URL.createObjectURL(file)
    this.previewTarget.src = url
    this.previewTarget.classList.remove("hidden")
    if (this.hasPlaceholderTarget) this.placeholderTarget.classList.add("hidden")
  }
}
