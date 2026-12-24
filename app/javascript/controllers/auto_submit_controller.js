import { Controller } from "@hotwired/stimulus"

const DELAY_MS = 300

// Kept across Turbo visits: the control to focus again once the filtered page is shown,
// so keyboard users do not lose their place.
let focusedId = null

// Submits a filter form shortly after a change. The delay groups quick changes
// (several checkboxes, or a date typed part by part) into one request.
export default class extends Controller {
  connect() {
    if (focusedId) document.getElementById(focusedId)?.focus({ preventScroll: true })
    focusedId = null
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  submit() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => {
      const active = document.activeElement
      focusedId = this.element.contains(active) ? active.id : null
      this.element.requestSubmit()
    }, DELAY_MS)
  }

  // Leaves empty fields out of the URL.
  dropBlanks({ formData }) {
    for (const [name, value] of [...formData.entries()]) {
      if (value === "") formData.delete(name)
    }
  }
}
