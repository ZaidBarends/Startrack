import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["calendar", "modal", "modalTitle", "modalBody", "modalFeedback"]
  static values = {
    eventsUrl: String
  }

  connect() {
    const FullCalendar = window.FullCalendar
    if (!FullCalendar) {
      this.renderError("Calendar assets failed to load.")
      return
    }

    this.selectedEvent = null
    this.boundHandleEscape = (event) => this.handleEscape(event)
    document.addEventListener("keydown", this.boundHandleEscape)

    if (this.hasModalTarget) {
      this.applyModalOverlayStyles()
    }

    this.calendar = new FullCalendar.Calendar(this.calendarTarget, {
      initialView: "dayGridMonth",
      height: "auto",
      dayMaxEvents: true,
      nowIndicator: true,
      headerToolbar: {
        left: "prev,next today",
        center: "title",
        right: "dayGridMonth,timeGridWeek,timeGridDay"
      },
      buttonText: {
        today: "Today",
        month: "Month",
        week: "Week",
        day: "Day"
      },
      editable: true,
      selectable: true,
      eventSources: [
        {
          url: this.eventsUrlValue,
          method: "GET"
        }
      ],
      dateClick: (info) => this.openCreateModal(info),
      eventClick: (info) => this.openEditModal(info),
      eventDrop: (info) => this.persistEventChange(info.event, info.revert),
      eventResize: (info) => this.persistEventChange(info.event, info.revert)
    })

    this.calendar.render()
  }

  disconnect() {
    document.removeEventListener("keydown", this.boundHandleEscape)

    if (this.calendar) {
      this.calendar.destroy()
    }
  }

  applyModalOverlayStyles() {
    if (!this.hasModalTarget) return

    this.modalTarget.style.position = "fixed"
    this.modalTarget.style.inset = "0"
    this.modalTarget.style.zIndex = "99999"
    this.modalTarget.style.overflowY = "auto"
    this.modalTarget.style.padding = "1rem"
  }

  handleEscape(event) {
    if (event.key === "Escape") {
      this.closeModal()
    }
  }

  openModal() {
    if (!this.hasModalTarget) return
    this.modalTarget.classList.remove("hidden")
  }

  closeModal() {
    if (!this.hasModalTarget) return
    this.modalTarget.classList.add("hidden")
    if (this.hasModalFeedbackTarget) this.modalFeedbackTarget.innerHTML = ""
    if (this.hasModalBodyTarget) this.modalBodyTarget.innerHTML = ""
  }

  animateClick(element) {
    if (!element) return

    element.classList.remove("calendar-click-pop")
    void element.offsetWidth
    element.classList.add("calendar-click-pop")
    setTimeout(() => element.classList.remove("calendar-click-pop"), 200)
  }

  openCreateModal(info) {
    if (!this.hasModalTarget || !this.hasModalTitleTarget || !this.hasModalBodyTarget) return

    this.animateClick(info.dayEl)
    this.selectedEvent = null

    const startAt = this.toLocalDateTimeValue(info.date)
    const endDate = new Date(info.date)
    endDate.setHours(endDate.getHours() + 1)
    const endAt = this.toLocalDateTimeValue(endDate)

    this.modalTitleTarget.textContent = "Create event"
    this.modalBodyTarget.innerHTML = `
      <form class="space-y-3" data-action="submit->calendar#createEventFromModal">
        <input type="text" name="title" placeholder="Event title" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm" required />
        <input type="datetime-local" name="start_at" value="${startAt}" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm" required />
        <input type="datetime-local" name="end_at" value="${endAt}" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm" required />
        <textarea name="description" rows="3" placeholder="Description (optional)" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"></textarea>
        <div class="flex justify-end">
          <button type="submit" class="rounded-lg border border-slate-900 bg-slate-900 px-4 py-2 text-sm font-medium text-white transition hover:bg-slate-700">Save</button>
        </div>
      </form>
    `
    this.openModal()
  }

  openEditModal(info) {
    if (!this.hasModalTarget || !this.hasModalTitleTarget || !this.hasModalBodyTarget) return

    info.jsEvent?.preventDefault()
    this.animateClick(info.el)

    const event = info.event
    const props = event.extendedProps || {}

    this.selectedEvent = event
    this.modalTitleTarget.textContent = event.title
    this.modalBodyTarget.innerHTML = `
      <p class="mb-2 text-xs uppercase tracking-wide text-slate-500">${props.event_type || "custom"} event</p>
      <form class="space-y-3" data-action="submit->calendar#updateSelectedEvent">
        <input type="text" name="title" value="${this.escapeValue(event.title)}" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm" required />
        <input type="datetime-local" name="start_at" value="${this.toLocalDateTimeValue(event.start)}" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm" required />
        <input type="datetime-local" name="end_at" value="${this.toLocalDateTimeValue(event.end || event.start)}" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm" required />
        <textarea name="description" rows="3" class="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm">${this.escapeValue(props.description || "")}</textarea>
        <div class="flex items-center justify-between gap-2">
          <button type="button" data-action="click->calendar#deleteSelectedEvent" class="rounded-lg border border-rose-200 bg-rose-50 px-4 py-2 text-sm font-medium text-rose-700 transition hover:bg-rose-100">Delete</button>
          <button type="submit" class="rounded-lg border border-slate-900 bg-slate-900 px-4 py-2 text-sm font-medium text-white transition hover:bg-slate-700">Save</button>
        </div>
      </form>
    `
    this.openModal()
  }

  async createEventFromModal(event) {
    event.preventDefault()
    const form = event.target

    const payload = {
      calendar_event: {
        title: form.title.value,
        description: form.description.value,
        event_type: "custom",
        start_at: form.start_at.value,
        end_at: form.end_at.value,
        all_day: false
      }
    }

    const response = await this.postEvent(payload)
    if (!response.ok) {
      this.renderError("Unable to create event. Check required fields.")
      return
    }

    this.closeModal()
    this.calendar.refetchEvents()
  }

  async persistEventChange(event, revertFn) {
    const response = await fetch(`${this.eventsUrlValue}/${event.id}`, {
      method: "PATCH",
      headers: this.jsonHeaders(),
      body: JSON.stringify({
        calendar_event: {
          title: event.title,
          start_at: event.start?.toISOString(),
          end_at: (event.end || event.start)?.toISOString(),
          all_day: event.allDay
        }
      })
    })

    if (!response.ok) {
      revertFn()
      this.renderError("Unable to save event changes.")
      return
    }

    const body = await response.json()
    this.replaceEventProps(event, body)
  }

  async updateSelectedEvent(event) {
    event.preventDefault()
    if (!this.selectedEvent) return

    const form = event.target
    const response = await fetch(`${this.eventsUrlValue}/${this.selectedEvent.id}`, {
      method: "PATCH",
      headers: this.jsonHeaders(),
      body: JSON.stringify({
        calendar_event: {
          title: form.title.value,
          description: form.description.value,
          start_at: form.start_at.value,
          end_at: form.end_at.value,
          all_day: this.selectedEvent.allDay
        }
      })
    })

    if (!response.ok) {
      this.renderError("Unable to update selected event.")
      return
    }

    const body = await response.json()
    this.replaceEventProps(this.selectedEvent, body)
    this.closeModal()
    this.calendar.refetchEvents()
  }

  async deleteSelectedEvent() {
    if (!this.selectedEvent) return

    const response = await fetch(`${this.eventsUrlValue}/${this.selectedEvent.id}`, {
      method: "DELETE",
      headers: this.jsonHeaders()
    })

    if (!response.ok) {
      this.renderError("Unable to delete event.")
      return
    }

    this.closeModal()
    this.selectedEvent = null
    this.calendar.refetchEvents()
  }

  postEvent(payload) {
    return fetch(this.eventsUrlValue, {
      method: "POST",
      headers: this.jsonHeaders(),
      body: JSON.stringify(payload)
    })
  }

  replaceEventProps(event, body) {
    if (!event || !body) return

    event.setProp("title", body.title)
    event.setStart(body.start)
    event.setEnd(body.end)
    if (body.extendedProps) {
      event.setExtendedProp("description", body.extendedProps.description)
      event.setExtendedProp("sync_status", body.extendedProps.sync_status)
      event.setExtendedProp("event_type", body.extendedProps.event_type)
      event.setExtendedProp("task_id", body.extendedProps.task_id)
    }
  }

  toLocalDateTimeValue(dateObj) {
    if (!dateObj) return ""

    const localDate = new Date(dateObj.getTime() - dateObj.getTimezoneOffset() * 60000)
    return localDate.toISOString().slice(0, 16)
  }

  renderNotice(message) {
    if (!this.hasModalFeedbackTarget) return
    this.modalFeedbackTarget.insertAdjacentHTML("afterbegin", `<p class=\"rounded bg-emerald-50 px-2 py-1 text-xs text-emerald-700\">${message}</p>`)
  }

  renderError(message) {
    if (!this.hasModalFeedbackTarget) return
    this.modalFeedbackTarget.insertAdjacentHTML("afterbegin", `<p class=\"rounded bg-rose-50 px-2 py-1 text-xs text-rose-700\">${message}</p>`)
  }

  escapeValue(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&#39;")
  }

  jsonHeaders() {
    return {
      "Content-Type": "application/json",
      "Accept": "application/json",
      "X-CSRF-Token": document.querySelector("meta[name='csrf-token']").content
    }
  }
}