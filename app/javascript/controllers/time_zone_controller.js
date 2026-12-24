import { Controller } from "@hotwired/stimulus"

// Fills the browser's IANA time zone (e.g. "Asia/Ho_Chi_Minh") into a hidden `time_zone`
// field: on the element itself, or inside it (button_to forms). The server validates it.
export default class extends Controller {
  connect() {
    let zone = ""
    try { zone = Intl.DateTimeFormat().resolvedOptions().timeZone || "" } catch (_) {}

    const field = this.element.name === "time_zone" ? this.element : this.element.querySelector("input[name='time_zone']")
    if (field) field.value = zone
  }
}
