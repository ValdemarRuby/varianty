import { Controller } from "@hotwired/stimulus"

// Countdown driven by a server-provided end time (epoch ms).
// Renders a circular progress ring + seconds text.
export default class extends Controller {
  static values = { endsAt: Number, total: Number }
  static targets = ["seconds", "ring"]

  connect() {
    this.tick = this.tick.bind(this)
    this.timer = setInterval(this.tick, 200)
    this.tick()
  }

  disconnect() {
    clearInterval(this.timer)
  }

  tick() {
    if (!this.hasEndsAtValue || this.endsAtValue === 0) return
    const now = Date.now()
    const remainingMs = Math.max(0, this.endsAtValue - now)
    const remaining = Math.ceil(remainingMs / 1000)
    const total = this.totalValue || 45

    if (this.hasSecondsTarget) this.secondsTarget.textContent = remaining

    const frac = Math.max(0, Math.min(1, remainingMs / (total * 1000)))
    if (this.hasRingTarget) {
      const circumference = 2 * Math.PI * 52
      this.ringTarget.style.strokeDasharray = `${circumference}`
      this.ringTarget.style.strokeDashoffset = `${circumference * (1 - frac)}`
      let color = "#2ecc71"
      if (remaining <= 10) color = "#f1c40f"
      if (remaining <= 5) color = "#e74c3c"
      this.ringTarget.style.stroke = color
    }

    if (remainingMs <= 0) {
      clearInterval(this.timer)
      this.element.dispatchEvent(new CustomEvent("timer:ended", { bubbles: true }))
    }
  }
}
