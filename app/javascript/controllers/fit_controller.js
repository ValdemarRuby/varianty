import { Controller } from "@hotwired/stimulus"

// Shrinks the shared screen's content until it fits the window,
// for example when 12 players all wrote long answers.
export default class extends Controller {
  connect() {
    this.fit = this.fit.bind(this)
    window.addEventListener("resize", this.fit)
    this.fit()
  }

  disconnect() {
    window.removeEventListener("resize", this.fit)
  }

  fit() {
    const stage = this.element
    let scale = 1
    stage.style.setProperty("--fit", scale)
    while (stage.scrollHeight > stage.clientHeight + 1 && scale > 0.4) {
      scale -= 0.03
      stage.style.setProperty("--fit", scale)
    }
  }
}
