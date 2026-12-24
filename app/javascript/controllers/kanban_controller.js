import { Controller } from "@hotwired/stimulus"

// Drag and drop on the board. A dropped card submits its own status menu, so moving a card works
// the same with the mouse, the keyboard and without JavaScript, and the server has the last word:
// the board refreshes itself after every move.
export default class extends Controller {
  static targets = ["list", "dialog", "error"]

  initialize() {
    this.sortables = new Map()
  }

  // Also called for lists that "Load more" adds later.
  async listTargetConnected(list) {
    const { default: Sortable } = await import("sortablejs") // only loaded on this page
    if (!list.isConnected || this.sortables.has(list)) return

    this.sortables.set(list, Sortable.create(list, {
      group: "board",
      sort: false, // cards are ordered by their latest activity
      draggable: "li",
      filter: "select",
      preventOnFilter: false,
      forceFallback: true, // the same behaviour in every browser
      fallbackTolerance: 5, // a click with an unsteady hand is still a click
      delay: 200, // on touch screens, a quick swipe scrolls
      delayOnTouchOnly: true,
      ghostClass: "opacity-40",
      onStart: ({ item }) => this.start(item),
      onEnd: ({ item, from, to }) => this.drop(item, from, to)
    }))
  }

  listTargetDisconnected(list) {
    this.sortables.get(list)?.destroy()
    this.sortables.delete(list)
  }

  start(card) {
    this.busy = true
    this.origin = { card, list: card.parentElement, next: card.nextElementSibling }
    this.errorTarget.hidden = true
  }

  drop(card, from, to) {
    const status = this.statusOf(to)
    if (status === this.statusOf(from)) {
      this.putBack()
    } else if (status === "closed") {
      this.dialogTarget.returnValue = ""
      this.dialogTarget.showModal() // goes on in `choose`
    } else {
      this.move(status)
    }
  }

  // The dialog closed: with the chosen status, or with nothing after Cancel or Escape.
  choose() {
    const status = this.dialogTarget.returnValue
    status ? this.move(status) : this.putBack()
  }

  move(status) {
    const form = this.origin.card.querySelector("form")
    form.querySelector("select").value = status
    this.busy = false
    form.requestSubmit()
  }

  // A status menu was submitted. Without an answer from the server, nothing has changed.
  finish({ detail: { success } }) {
    if (success) {
      this.origin = null
    } else {
      if (this.origin) this.putBack()
      this.errorTarget.hidden = false
    }
  }

  putBack() {
    const { card, list, next } = this.origin
    card.querySelector("form").reset()
    list.insertBefore(card, next?.parentElement === list ? next : null)
    this.origin = null
    this.busy = false
  }

  statusOf(list) {
    return list.closest("[data-status]").dataset.status
  }

  // morph_guard.js leaves the board alone while a card is in the air.
  set busy(value) {
    this.element.toggleAttribute("data-busy", value)
  }
}
