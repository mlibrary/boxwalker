import { Controller } from "@hotwired/stimulus"

// Keeps the "Using These Materials" section (Arclight calls it "access") in view
// while Contents above it loads and grows. Stops once the reader scrolls, clicks or types.
export default class extends Controller {
  connect() {
    this.hold()
  }

  hold() {
    this.holding = location.hash === `#${this.element.id}`
  }

  release() {
    this.holding = false
  }

  realign({ target }) {
    if (!this.holding || !target.closest("#contents")) return
    // Chrome usually keeps the section in place itself; a 1px correction looks like a flicker.
    const wanted = parseFloat(getComputedStyle(document.documentElement).scrollPaddingTop) || 0
    if (Math.abs(this.element.getBoundingClientRect().top - wanted) > 2) this.element.scrollIntoView()
  }
}
