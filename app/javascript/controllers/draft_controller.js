import { Controller } from "@hotwired/stimulus"

// When the time is up, sends whatever the player has typed so far.
export default class extends Controller {
  static targets = ["text"]

  send() {
    if (this.hasTextTarget && this.textTarget.value.trim() !== "") {
      this.textTarget.form.requestSubmit()
    }
  }
}
