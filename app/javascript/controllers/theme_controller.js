import { Controller } from "@hotwired/stimulus"

const THEMES = ["light", "dark", "system"]
const STORAGE_KEY = "theme"

// Light / dark / system theme switcher. "system" removes [data-theme] so DaisyUI
// follows prefers-color-scheme. The choice is kept in localStorage (saved on the
// user record from M1/05); the inline script in the layout applies it before paint.
export default class extends Controller {
  static targets = ["option"]

  connect() {
    this.apply(this.current)
  }

  choose(event) {
    const theme = event.params.theme
    if (!THEMES.includes(theme)) return

    try { localStorage.setItem(STORAGE_KEY, theme) } catch (_) {}
    this.apply(theme)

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

  get current() {
    let saved = null
    try { saved = localStorage.getItem(STORAGE_KEY) } catch (_) {}
    return THEMES.includes(saved) ? saved : "system"
  }
}
