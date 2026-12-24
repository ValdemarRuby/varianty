import { Controller } from "@hotwired/stimulus"

// Brings the list back to the same place after an action that reloads it.
// #save remembers the position; the next time the list opens, it is restored.
export default class extends Controller {
  static values = { key: String }

  connect() {
    const top = sessionStorage.getItem(this.keyValue)
    if (top === null) return

    sessionStorage.removeItem(this.keyValue)
    // Turbo scrolls to the top while rendering, so wait until it has finished.
    let done = false
    const restore = () => {
      if (!done) window.scrollTo(0, Number(top))
      done = true
    }
    document.addEventListener("turbo:load", restore, { once: true })
    setTimeout(restore, 300)
  }

  save() {
    sessionStorage.setItem(this.keyValue, window.scrollY)
  }
}
