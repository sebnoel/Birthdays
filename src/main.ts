import './style.css'

type Birthday = {
  id: string
  firstName: string
  lastName: string
  day: number
  month: number
  year: number
  group: string
}

const STORAGE_KEY = 'birthday-book.v1'
const SETTINGS_KEY = 'birthday-book.settings.v1'
const SHARE_MARKER = 'BIRTHDAY_BOOK_SHARE\n'
const sampleBirthdays: Birthday[] = [
  { id: crypto.randomUUID(), firstName: 'Alexandra', lastName: 'Martin', day: 12, month: 11, year: 1969, group: 'Family' },
  { id: crypto.randomUUID(), firstName: 'Mathilde', lastName: 'Moreau', day: 30, month: 11, year: 2002, group: 'Family' },
  { id: crypto.randomUUID(), firstName: 'Romain', lastName: 'Leroy', day: 7, month: 12, year: 2004, group: 'Friends' },
]

const storedBirthdays = localStorage.getItem(STORAGE_KEY)
let birthdays: Birthday[] = storedBirthdays ? parseBirthdays(JSON.parse(storedBirthdays)) : sampleBirthdays
let reminderTime = localStorage.getItem(SETTINGS_KEY) ?? '09:00'
let searchTerm = ''
let selectedGroup = 'All groups'
const selectedIds = new Set<string>()
let editingId: string | null = null
let toastTimer = 0

const app = document.querySelector<HTMLDivElement>('#app')
if (!app) throw new Error('App root element is missing')

function parseBirthdays(value: unknown): Birthday[] {
  if (!Array.isArray(value)) return []

  return value.filter((item): item is Birthday =>
    typeof item === 'object' &&
    item !== null &&
    typeof item.id === 'string' &&
    typeof item.firstName === 'string' &&
    typeof item.lastName === 'string' &&
    Number.isInteger(item.day) &&
    Number.isInteger(item.month) &&
    Number.isInteger(item.year) &&
    typeof item.group === 'string' &&
    isValidBirthday(item.day, item.month, item.year),
  )
}

function isValidBirthday(day: number, month: number, year: number): boolean {
  if (month < 1 || month > 12 || day < 1 || day > 31 || year < 1) return false
  const date = new Date(Date.UTC(year, month - 1, day))
  return date.getUTCFullYear() === year && date.getUTCMonth() === month - 1 && date.getUTCDate() === day
}

function escapeHtml(value: string): string {
  return value.replace(/[&<>"']/g, (character) => ({
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#39;',
  })[character]!)
}

function nextBirthday(birthday: Birthday, now = new Date()): Date {
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate())
  let date = new Date(now.getFullYear(), birthday.month - 1, birthday.day)
  if (date < today) date = new Date(now.getFullYear() + 1, birthday.month - 1, birthday.day)
  return date
}

function daysUntil(birthday: Birthday, now = new Date()): number {
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate())
  return Math.round((nextBirthday(birthday, now).getTime() - today.getTime()) / 86_400_000)
}

function dateLabel(birthday: Birthday): string {
  const days = daysUntil(birthday)
  if (days === 0) return 'Today!'
  if (days === 1) return 'Tomorrow!'
  return new Intl.DateTimeFormat('en', { day: 'numeric', month: 'long' }).format(
    new Date(2000, birthday.month - 1, birthday.day),
  )
}

function ageOnNextBirthday(birthday: Birthday): number {
  return nextBirthday(birthday).getFullYear() - birthday.year
}

function fullName(birthday: Birthday): string {
  return [birthday.firstName, birthday.lastName].filter(Boolean).join(' ')
}

function sortedBirthdays(items = birthdays): Birthday[] {
  return [...items].sort((a, b) => daysUntil(a) - daysUntil(b) || a.firstName.localeCompare(b.firstName))
}

function visibleBirthdays(): Birthday[] {
  const term = searchTerm.trim().toLocaleLowerCase()
  return sortedBirthdays(birthdays.filter((birthday) => {
    const matchesGroup = selectedGroup === 'All groups' || birthday.group === selectedGroup
    const matchesSearch = !term || `${fullName(birthday)} ${birthday.group}`.toLocaleLowerCase().includes(term)
    return matchesGroup && matchesSearch
  }))
}

function persist(): void {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(birthdays))
}

function showToast(message: string): void {
  const toast = document.querySelector<HTMLDivElement>('#toast')
  if (!toast) return
  toast.textContent = message
  toast.classList.add('visible')
  window.clearTimeout(toastTimer)
  toastTimer = window.setTimeout(() => toast.classList.remove('visible'), 2800)
}

function renderRows(): string {
  const rows = visibleBirthdays()
  if (rows.length === 0) {
    return `<div class="empty-state"><span class="empty-icon">✳</span><strong>No birthdays found</strong><span>Try another search or add someone new.</span></div>`
  }

  return rows.map((birthday) => {
    const soon = daysUntil(birthday) <= 7
    return `
      <article class="birthday-row${soon ? ' is-soon' : ''}">
        <label class="select-cell" aria-label="Select ${escapeHtml(fullName(birthday))}">
          <input type="checkbox" data-select-id="${escapeHtml(birthday.id)}" ${selectedIds.has(birthday.id) ? 'checked' : ''}>
          <span class="checkmark"></span>
        </label>
        <div class="person-cell">
          <span class="avatar">${escapeHtml(birthday.firstName.charAt(0).toUpperCase())}</span>
          <span class="person-name">${escapeHtml(fullName(birthday))}</span>
        </div>
        <span class="date-cell${soon ? ' date-soon' : ''}">${escapeHtml(dateLabel(birthday))}</span>
        <span class="age-cell">${ageOnNextBirthday(birthday)} <span>years</span></span>
        <span class="group-pill">${escapeHtml(birthday.group)}</span>
        <button class="row-edit icon-button" data-edit-id="${escapeHtml(birthday.id)}" aria-label="Edit ${escapeHtml(fullName(birthday))}" title="Edit birthday">•••</button>
      </article>
    `
  }).join('')
}

function render(): void {
  const groups = [...new Set(birthdays.map((birthday) => birthday.group).filter(Boolean))].sort()
  const nextUp = sortedBirthdays().slice(0, 3)
  const visible = visibleBirthdays()
  const selectedVisible = visible.filter((birthday) => selectedIds.has(birthday.id)).length
  const todayCount = birthdays.filter((birthday) => daysUntil(birthday) === 0).length
  const upcomingCount = birthdays.filter((birthday) => daysUntil(birthday) <= 7).length

  app!.innerHTML = `
    <div class="app-shell">
      <header class="topbar">
        <a class="brand" href="#" aria-label="Birthday Book home">
          <span class="brand-mark" aria-hidden="true">b.</span>
          <span>birthday<span class="brand-light">book</span></span>
        </a>
        <div class="topbar-right">
          <span class="sync-state"><span class="sync-dot"></span> Saved on this device</span>
          <button class="avatar-button" aria-label="Your profile">S</button>
        </div>
      </header>

      <main class="page-content">
        <section class="welcome-row">
          <div>
            <p class="eyebrow">YOUR LITTLE BLACK BOOK</p>
            <h1>Make every birthday <span>count.</span></h1>
            <p class="welcome-copy">A thoughtful reminder for all the people who make your world.</p>
          </div>
          <button class="primary-button add-birthday" data-action="add"><span class="plus">+</span> Add a birthday</button>
        </section>

        <section class="overview-grid" aria-label="Birthday overview">
          <div class="widget-card">
            <div class="widget-topline"><span class="widget-label"><span class="tiny-spark">✳</span> UP NEXT</span><span class="widget-menu">•••</span></div>
            <div class="widget-list">
              ${nextUp.length ? nextUp.map((birthday) => `
                <div class="widget-row">
                  <span class="widget-name">${escapeHtml(birthday.firstName)}</span>
                  <span class="widget-date">${escapeHtml(dateLabel(birthday))}</span>
                  <strong class="widget-age">${ageOnNextBirthday(birthday)} <small>years</small></strong>
                </div>
              `).join('') : '<p class="widget-empty">Add a birthday to see it here.</p>'}
            </div>
            <div class="widget-footer">A little preview of your home screen widget <span>↗</span></div>
          </div>

          <div class="stats-column">
            <article class="stat-card">
              <span class="stat-icon peach">✳</span>
              <div><span class="stat-label">IN YOUR BOOK</span><strong>${birthdays.length}</strong><span class="stat-caption">people to celebrate</span></div>
            </article>
            <article class="stat-card">
              <span class="stat-icon lilac">♧</span>
              <div><span class="stat-label">COMING UP SOON</span><strong>${upcomingCount}</strong><span class="stat-caption">${todayCount ? `${todayCount} birthday today` : 'in the next 7 days'}</span></div>
            </article>
          </div>
        </section>

        <section class="list-section">
          <div class="list-heading">
            <div>
              <p class="eyebrow">ALL YOUR PEOPLE</p>
              <h2>Birthday list <span class="count-badge">${birthdays.length}</span></h2>
            </div>
            <div class="list-tools">
              <label class="search-box"><span aria-hidden="true">⌕</span><input id="search-input" type="search" placeholder="Find someone..." value="${escapeHtml(searchTerm)}" aria-label="Search birthdays"></label>
              <label class="filter-box"><span class="sr-only">Filter by group</span><select id="group-filter" aria-label="Filter by group"><option>All groups</option>${groups.map((group) => `<option ${group === selectedGroup ? 'selected' : ''}>${escapeHtml(group)}</option>`).join('')}</select><span aria-hidden="true">⌄</span></label>
            </div>
          </div>

          <div class="list-actions">
            <label class="select-all"><input id="select-all" type="checkbox" ${visible.length > 0 && selectedVisible === visible.length ? 'checked' : ''}><span class="checkmark"></span> Select all</label>
            <div class="share-actions">
              <span class="selection-count">${selectedIds.size ? `${selectedIds.size} selected` : ''}</span>
              <button class="text-button" data-action="share-selected" ${selectedIds.size ? '' : 'disabled'}>↗ Share selected</button>
              <button class="text-button" data-action="share-group" ${selectedGroup !== 'All groups' ? '' : 'disabled'}>▤ Share group</button>
            </div>
          </div>
          <div class="birthday-list">${renderRows()}</div>
          <div class="list-bottom"><span>Every good thing starts with remembering.</span><button class="subtle-button" data-action="export">↓ Back up your list</button></div>
        </section>

        <section class="reminder-card">
          <div class="reminder-icon">◷</div>
          <div class="reminder-copy"><strong>A gentle nudge, right on time.</strong><span>Choose when you’d like to be reminded about birthdays.</span></div>
          <label class="time-picker"><span class="sr-only">Reminder time</span><input id="reminder-time" type="time" value="${escapeHtml(reminderTime)}"></label>
          <button class="outline-button" data-action="enable-notifications">Enable reminders</button>
        </section>

        <div class="privacy-note"><span>♡</span> Your list is private and saved on this device in this preview. Cloud sync and the iOS home screen widget are not connected yet.</div>
      </main>

      <footer class="footer"><span>birthdaybook <span>·</span> remember the little things</span><div><button data-action="import">Import a shared list</button><span>Data stays on this device</span></div></footer>
    </div>

    <dialog id="birthday-dialog" class="modal">
      <form id="birthday-form" novalidate>
        <div class="modal-heading"><div><p class="eyebrow">ADD TO YOUR BOOK</p><h2 id="form-title">A new reason to celebrate</h2></div><button type="button" class="modal-close" data-action="close-modal" aria-label="Close">×</button></div>
        <div class="form-grid">
          <label>First name<input name="firstName" required maxlength="60" autocomplete="given-name" placeholder="e.g. Maya"></label>
          <label>Last name<input name="lastName" required maxlength="60" autocomplete="family-name" placeholder="e.g. Chen"></label>
          <label>Day<input name="day" type="number" min="1" max="31" required inputmode="numeric" placeholder="DD"></label>
          <label>Month<input name="month" type="number" min="1" max="12" required inputmode="numeric" placeholder="MM"></label>
          <label>Year<input name="year" type="number" min="1" max="${new Date().getFullYear()}" required inputmode="numeric" placeholder="YYYY"></label>
          <label>Group<input name="group" list="group-options" maxlength="40" placeholder="Family, friends..."><datalist id="group-options">${groups.map((group) => `<option value="${escapeHtml(group)}">`).join('')}</datalist></label>
        </div>
        <p class="form-hint">The year is only used to work out their age on their next birthday.</p>
        <div class="modal-actions"><button id="delete-birthday-button" type="button" class="delete-button" data-action="delete-birthday" ${editingId ? '' : 'hidden'}>Delete</button><span class="modal-action-spacer"></span><button type="button" class="outline-button" data-action="close-modal">Cancel</button><button type="submit" class="primary-button">Save birthday</button></div>
      </form>
    </dialog>

    <dialog id="import-dialog" class="modal import-modal">
      <form id="import-form">
        <div class="modal-heading"><div><p class="eyebrow">BRING YOUR PEOPLE TOGETHER</p><h2>Import a shared list</h2></div><button type="button" class="modal-close" data-action="close-modal" aria-label="Close">×</button></div>
        <p class="import-copy">Paste the birthday list someone shared with you. Imported birthdays are added to your book.</p>
        <label class="import-label" for="shared-data">Shared birthday data</label>
        <textarea id="shared-data" name="sharedData" rows="7" required placeholder="Paste the shared birthday list here..."></textarea>
        <div class="modal-actions"><button type="button" class="outline-button" data-action="close-modal">Cancel</button><button type="submit" class="primary-button">Add to my list</button></div>
      </form>
    </dialog>
    <div id="toast" class="toast" role="status" aria-live="polite"></div>
  `

  bindEvents()
}

function openBirthdayForm(birthday?: Birthday): void {
  editingId = birthday?.id ?? null
  const dialog = document.querySelector<HTMLDialogElement>('#birthday-dialog')!
  const form = document.querySelector<HTMLFormElement>('#birthday-form')!
  form.reset()
  document.querySelector<HTMLHeadingElement>('#form-title')!.textContent = birthday ? 'Edit birthday details' : 'A new reason to celebrate'
  document.querySelector<HTMLButtonElement>('#delete-birthday-button')!.hidden = !birthday

  if (birthday) {
    for (const [field, value] of Object.entries(birthday)) {
      const input = form.elements.namedItem(field)
      if (input instanceof HTMLInputElement) input.value = String(value)
    }
  }
  dialog.showModal()
  form.querySelector<HTMLInputElement>('[name="firstName"]')?.focus()
}

function shareBirthdays(items: Birthday[]): void {
  if (!items.length) {
    showToast('There are no birthdays to share yet.')
    return
  }

  const text = `${SHARE_MARKER}${JSON.stringify(items.map(({ id: _id, ...birthday }) => birthday), null, 2)}`
  if (navigator.share) {
    void navigator.share({ title: 'A birthday list for you', text }).then(
      () => showToast('Your birthday list is ready to share.'),
      (error: unknown) => {
        if (error instanceof DOMException && error.name === 'AbortError') return
        showToast('Could not open sharing. Try backing up your list instead.')
      },
    )
    return
  }

  if (!navigator.clipboard?.writeText) {
    showToast('Sharing is unavailable here. Back up the list as JSON instead.')
    return
  }
  void navigator.clipboard.writeText(text).then(
    () => showToast('Shared list copied. Send it to someone with Birthday Book.'),
    () => showToast('Could not copy the list. Please try again.'),
  )
}

function exportBirthdays(): void {
  const file = new Blob([JSON.stringify(birthdays, null, 2)], { type: 'application/json' })
  const url = URL.createObjectURL(file)
  const link = document.createElement('a')
  link.href = url
  link.download = 'birthday-book.json'
  link.click()
  URL.revokeObjectURL(url)
  showToast('Your birthday list has been backed up.')
}

function checkBirthdayReminders(): void {
  if (!('Notification' in window) || Notification.permission !== 'granted') return
  const now = new Date()
  const [hour, minute] = reminderTime.split(':').map(Number)
  if (now.getHours() !== hour || now.getMinutes() !== minute) return

  for (const birthday of birthdays.filter((item) => daysUntil(item, now) === 0)) {
    const key = `birthday-book.notified.${birthday.id}.${now.getFullYear()}`
    if (localStorage.getItem(key)) continue
    new Notification(`It's ${fullName(birthday)}'s birthday!`, {
      body: `They're turning ${ageOnNextBirthday(birthday)} today. Make their day.`,
      icon: new URL('favicon.svg', document.baseURI).toString(),
    })
    localStorage.setItem(key, 'true')
  }
}

function bindEvents(): void {
  document.querySelector<HTMLButtonElement>('[data-action="add"]')!.addEventListener('click', () => openBirthdayForm())
  document.querySelector<HTMLSelectElement>('#group-filter')!.addEventListener('change', (event) => {
    selectedGroup = (event.currentTarget as HTMLSelectElement).value
    render()
  })
  document.querySelector<HTMLInputElement>('#search-input')!.addEventListener('input', (event) => {
    const input = event.currentTarget as HTMLInputElement
    searchTerm = input.value
    const cursor = input.selectionStart
    render()
    const nextInput = document.querySelector<HTMLInputElement>('#search-input')!
    nextInput.focus()
    if (cursor !== null) nextInput.setSelectionRange(cursor, cursor)
  })
  document.querySelector<HTMLInputElement>('#select-all')!.addEventListener('change', (event) => {
    const checked = (event.currentTarget as HTMLInputElement).checked
    for (const birthday of visibleBirthdays()) {
      if (checked) selectedIds.add(birthday.id)
      else selectedIds.delete(birthday.id)
    }
    render()
  })
  document.querySelectorAll<HTMLInputElement>('[data-select-id]').forEach((checkbox) => {
    checkbox.addEventListener('change', () => {
      const id = checkbox.dataset.selectId!
      if (checkbox.checked) selectedIds.add(id)
      else selectedIds.delete(id)
      render()
    })
  })
  document.querySelectorAll<HTMLButtonElement>('[data-edit-id]').forEach((button) => {
    button.addEventListener('click', () => {
      const birthday = birthdays.find((item) => item.id === button.dataset.editId)
      if (birthday) openBirthdayForm(birthday)
    })
  })

  document.querySelector<HTMLFormElement>('#birthday-form')!.addEventListener('submit', (event) => {
    event.preventDefault()
    const form = event.currentTarget as HTMLFormElement
    if (!form.reportValidity()) return
    const values = new FormData(form)
    const day = Number(values.get('day'))
    const month = Number(values.get('month'))
    const year = Number(values.get('year'))
    if (!isValidBirthday(day, month, year)) {
      showToast('Please enter a real calendar date.')
      return
    }

    const birthday: Birthday = {
      id: editingId ?? crypto.randomUUID(),
      firstName: String(values.get('firstName')).trim(),
      lastName: String(values.get('lastName')).trim(),
      day,
      month,
      year,
      group: String(values.get('group')).trim() || 'Other',
    }
    if (editingId) birthdays = birthdays.map((item) => item.id === editingId ? birthday : item)
    else birthdays = [...birthdays, birthday]
    persist()
    document.querySelector<HTMLDialogElement>('#birthday-dialog')!.close()
    showToast(editingId ? 'Birthday details updated.' : 'Birthday added to your book.')
    editingId = null
    render()
  })

  document.querySelector<HTMLFormElement>('#import-form')!.addEventListener('submit', (event) => {
    event.preventDefault()
    const form = event.currentTarget as HTMLFormElement
    const raw = String(new FormData(form).get('sharedData') ?? '').trim().replace(new RegExp(`^${SHARE_MARKER}`), '')
    let imported: Birthday[]
    try {
      const value: unknown = JSON.parse(raw)
      if (!Array.isArray(value)) throw new Error('Expected a list')
      imported = value.map((item: unknown) => {
        if (typeof item !== 'object' || item === null) throw new Error('Invalid birthday')
        const candidate = item as Record<string, unknown>
        const birthday: Birthday = {
          id: crypto.randomUUID(),
          firstName: String(candidate.firstName ?? ''),
          lastName: String(candidate.lastName ?? ''),
          day: Number(candidate.day),
          month: Number(candidate.month),
          year: Number(candidate.year),
          group: String(candidate.group ?? 'Shared'),
        }
        if (!birthday.firstName || !birthday.lastName || !isValidBirthday(birthday.day, birthday.month, birthday.year)) {
          throw new Error('Invalid birthday')
        }
        return birthday
      })
    } catch {
      showToast('That shared list could not be read. Check the copied text and try again.')
      return
    }
    birthdays = [...birthdays, ...imported]
    persist()
    document.querySelector<HTMLDialogElement>('#import-dialog')!.close()
    showToast(`${imported.length} ${imported.length === 1 ? 'birthday' : 'birthdays'} added to your book.`)
    render()
  })

  document.querySelector<HTMLInputElement>('#reminder-time')!.addEventListener('change', (event) => {
    reminderTime = (event.currentTarget as HTMLInputElement).value
    localStorage.setItem(SETTINGS_KEY, reminderTime)
    showToast(`Reminder time set to ${reminderTime}.`)
  })

  document.querySelectorAll<HTMLButtonElement>('[data-action]').forEach((button) => {
    button.addEventListener('click', async () => {
      switch (button.dataset.action) {
        case 'share-selected':
          shareBirthdays(birthdays.filter((birthday) => selectedIds.has(birthday.id)))
          break
        case 'share-group':
          shareBirthdays(birthdays.filter((birthday) => birthday.group === selectedGroup))
          break
        case 'export':
          exportBirthdays()
          break
        case 'import':
          document.querySelector<HTMLFormElement>('#import-form')!.reset()
          document.querySelector<HTMLDialogElement>('#import-dialog')!.showModal()
          break
        case 'close-modal':
          button.closest('dialog')?.close()
          break
        case 'delete-birthday': {
          if (!editingId) break
          const birthday = birthdays.find((item) => item.id === editingId)
          if (!birthday || !window.confirm(`Delete ${fullName(birthday)} from your birthday book?`)) break
          birthdays = birthdays.filter((item) => item.id !== editingId)
          selectedIds.delete(editingId)
          persist()
          document.querySelector<HTMLDialogElement>('#birthday-dialog')!.close()
          editingId = null
          showToast('Birthday removed from your book.')
          render()
          break
        }
        case 'enable-notifications':
          if (!('Notification' in window)) {
            showToast('Notifications are not available in this browser.')
            break
          }
          if (Notification.permission === 'denied') {
            showToast('Notifications are blocked. Allow them in your browser settings.')
            break
          }
          if (Notification.permission === 'default') {
            await Notification.requestPermission()
          }
          if (Notification.permission === 'granted') {
            showToast(`Reminders enabled for ${reminderTime} while Birthday Book is open.`)
            checkBirthdayReminders()
          } else {
            showToast('Notifications were not enabled.')
          }
          break
      }
    })
  })
}

if (!storedBirthdays) persist()
render()
window.setInterval(checkBirthdayReminders, 30_000)
