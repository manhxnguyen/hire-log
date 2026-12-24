// Pages refresh themselves by morphing when their data changes on the server. That must not
// disturb what the user is doing: a form with the cursor or unsaved input in it is left as it
// is, and so is a flash message that is still showing. A form that was just sent is done with.
// While a card is dragged, the whole Kanban board waits ([data-busy]).

const isChanged = (field) => {
  if (field.type === "hidden" || field.type === "submit") return false
  if (field.type === "checkbox" || field.type === "radio") return field.checked !== field.defaultChecked
  if (field instanceof HTMLSelectElement) {
    const initial = [...field.options].findIndex((option) => option.defaultSelected)
    return field.selectedIndex !== Math.max(initial, 0)
  }
  return field.value !== field.defaultValue
}

const sentForms = new WeakSet()

const isInUse = (form) =>
  !sentForms.has(form) && (form.contains(document.activeElement) || [...form.elements].some(isChanged))

document.addEventListener("turbo:submit-end", (event) => {
  if (event.detail.success) sentForms.add(event.target)
})
document.addEventListener("input", (event) => sentForms.delete(event.target.form))

document.addEventListener("turbo:before-morph-element", (event) => {
  const { currentElement, newElement } = event.detail

  if (currentElement.id === "flash") {
    if (!newElement?.childElementCount) event.preventDefault()
  } else if (currentElement.matches("[data-busy]")) {
    event.preventDefault()
  } else if (currentElement.matches("form, turbo-frame, details")) {
    const forms = currentElement.matches("form") ? [currentElement] : [...currentElement.querySelectorAll("form")]
    if (forms.some(isInUse)) event.preventDefault()
  }
})
