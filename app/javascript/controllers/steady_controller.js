import { Controller } from "@hotwired/stimulus"

// Keeps the question you are numbering in the same place on the screen while
// the list of the game order above it grows or shrinks.
export default class extends Controller {
  connect() {
    this.steady = (event) => {
      const render = event.detail.render
      event.detail.render = async (stream) => {
        const top = this.top
        await render(stream)
        if (top !== null && this.top !== null) window.scrollBy(0, this.top - top)
      }
    }
    document.addEventListener("turbo:before-stream-render", this.steady)
  }

  disconnect() {
    document.removeEventListener("turbo:before-stream-render", this.steady)
  }

  remember(event) {
    this.form = event.target
  }

  get top() {
    return this.form?.isConnected ? this.form.getBoundingClientRect().top : null
  }
}
