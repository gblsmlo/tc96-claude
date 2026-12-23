import { escapeHtml, money, sum } from './format'
import type { Order } from './orders'

const list = document.querySelector('#orders')!
const status = document.querySelector('#status')!

async function render(): Promise<void> {
  const orders = (await (await fetch('/api/orders')).json()) as Order[]
  list.innerHTML = orders
    .map((order) => `<li>${escapeHtml(order.customer)}: ${money(order.amount)} <input aria-label="Note for ${escapeHtml(order.customer)}" value="${escapeHtml(order.note)}"> <button data-id="${order.id}">Save note for ${escapeHtml(order.customer)}</button></li>`)
    .join('')
  document.querySelector('#total')!.textContent = `Total: ${money(sum(orders.map((order) => order.amount)))}`
}

list.addEventListener('click', async (event) => {
  const button = (event.target as HTMLElement).closest('button')
  if (!button) return
  const note = button.parentElement!.querySelector('input')!.value
  const response = await fetch(`/api/orders/${button.dataset.id}/note`, { method: 'PUT', body: JSON.stringify({ note }) })
  status.textContent = response.ok ? 'Saved' : 'Not saved'
})

void render()
