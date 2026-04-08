import { Controller } from "@hotwired/stimulus"
import Sortable from "sortablejs"

export default class extends Controller {
  connect() {
    this.initializeSortable()
  }

  initializeSortable() {
    const container = this.element.querySelector('[data-sortable-container]')
    
    if (!container) return
    
    Sortable.create(container, {
      handle: '.cursor-move',
      animation: 150,
      ghostClass: 'bg-blue-50',
      onEnd: () => this.saveWidgetOrder()
    })
  }

  saveWidgetOrder() {
    const container = this.element.querySelector('[data-sortable-container]')
    if (!container) return
    
    const widgetWrappers = container.querySelectorAll('[data-widget-wrapper]')
    const widgetOrder = Array.from(widgetWrappers).map(wrapper => wrapper.getAttribute('data-widget-wrapper'))
    
    // Send AJAX request to save order
    fetch('/dashboard_preferences', {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': document.querySelector('[name="csrf-token"]').content
      },
      body: JSON.stringify({
        dashboard_preferences: {
          widget_order: widgetOrder
        }
      })
    })
    .catch(error => console.error('Error saving widget order:', error))
  }
}

