import { Controller } from "@hotwired/stimulus"

// Removes a player's snowflake once it has finished falling.
export default class extends Controller {
  landed(event) {
    if (event.target === this.element) this.element.remove()
  }
}
