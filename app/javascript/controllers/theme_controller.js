import { Controller } from "@hotwired/stimulus"

const THEMES = ["light", "dark", "system"]
const STORAGE_KEY = "theme"

// Light / dark / system theme switcher. "system" removes [data-theme] so DaisyUI
// follows prefers-color-scheme. The choice is kept in localStorage; for a signed-in user
// (urlValue present) it is also saved on the account so it follows them to other devices.
export default class extends Controller {
  static targets = ["option"]
  static values = { url: String }

  connect() {
    this.apply(this.current)
  }

  choose(event) {
    const theme = event.params.theme
    if (!THEMES.includes(theme)) return

    try { localStorage.setItem(STORAGE_KEY, theme) } catch (_) {}
    this.apply(theme)
    this.save(theme)

    // DaisyUI dropdowns stay open while focused; blur to close the menu after a choice.
    document.activeElement?.blur()
  }

  apply(theme) {
    const root = document.documentElement
    if (theme === "system") delete root.dataset.theme
    else root.dataset.theme = theme

    this.optionTargets.forEach((option) => {
      option.setAttribute("aria-pressed", String(option.dataset.themeThemeParam === theme))
    })
  }

  save(theme) {
    if (!this.urlValue) return

    document.documentElement.dataset.userTheme = theme
    fetch(this.urlValue, {
      method: "PATCH",
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content || ""
      },
      body: JSON.stringify({ user: { theme } })
    }).catch(() => {}) // the theme still applies locally; it syncs again on the next choice
  }

  get current() {
    let saved = null
    try { saved = localStorage.getItem(STORAGE_KEY) } catch (_) {}
    return THEMES.includes(saved) ? saved : "system"
  }
}
