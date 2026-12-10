# Owner / Admin: Backend Requirements

**App:** JVR Agan Vegetables Mandi (Flutter) · **Analysed:** commit `b9acb10` · **Scope:** Owner role only

## How to read this document

| Marker | Meaning |
|---|---|
| **Existing** | In the app today. Everything is existing unless marked otherwise. |
| **Backend** | Something the server must provide or enforce to support existing behaviour. |
| **Suggested** | Not in the app. A proposal to be approved before building. |
| `I-nn` | An entry in the [issues list](#9-missing-functionality-inconsistencies-and-issues). |

Today all data is held in memory (`lib/core/data/mock/`) and is lost when the app closes. There is no server, database, token or stored session.

Words used in the app and in this document:

| App term | Meaning |
|---|---|
| Store | The customer. There is no separate customer entity. |
| Order item | One vegetable line on an order. |
| Task | The same thing as an order item, seen as work for a worker. |
| Money entry | A payment in either direction between the owner and a store: "I gave" or "I got". |
| Expense | Money the owner spent (wages, diesel, rent and so on). |

---

## 1. Screens the Owner can open

Bottom navigation: **Home · Orders · Reports · Finance · More**

| # | Screen | Route | Reached from |
|---|---|---|---|
| S1 | Login | `/login` | App start |
| S2 | Create account (owner variant) | `/register` | Login |
| S3 | Home | `/home` | Tab |
| S4 | Reminders | `/reminders` | Home bell, tomorrow banner |
| S5 | Orders | `/orders` | Tab, Home tiles |
| S6 | New order | `/orders/new` | Home button, Orders button |
| S7 | Order details | `/orders/:id` | Home, Orders, Reminders |
| S8 | Reports | `/reports` | Tab, Home donut |
| S9 | Finance (Stores, My expenses) | `/finance` | Tab |
| S10 | Store account | `/finance/stores/:id` | Finance |
| S11 | Add money entry | `/finance/entry` | Finance, Store account |
| S12 | Add expense | `/finance/expense` | Finance |
| S13 | More | `/more` | Tab |
| S14 | Workers | `/more/workers` | More |
| S15 | Add / Edit worker | `/more/workers/new`, `/more/workers/:id` | Workers |
| S16 | Business profile | `/settings/business` | More |
| S17 | Backup status | `/settings/backup` | More |

Behaviour shared by data screens: a loading skeleton, an error banner with **Try again**, and empty or "not found" states on some screens. The backend only has to return clear errors for these to work.

---

## 2. Screen by screen

### S1. Login

**Purpose:** sign in. The account decides the role.

**Actions:** enter mobile and password, show or hide password, Login, "Forgot password?" (shows the message "Ask the owner to reset your password."), open Create account. Long-pressing the version text toggles a developer "offline" switch.

**Input**

| Field | Required | Validation |
|---|---|---|
| Mobile number | Yes | Exactly 10 digits after removing non-digits |
| Password | Yes | At least 6 characters |

Both fields are **pre-filled with the owner's demo credentials** (I-02).

**Output:** user `{name, phone, role, workerId?}`, then Home. On failure: "Wrong mobile number or password".

**Rules**
- Today the owner is whoever has the number `9876543210`, hard-coded.
- Accounts that never set a password use `mandi1234` (I-03).
- The session is not saved. Restarting the app signs the user out.

**APIs:** `POST /auth/login`

### S2. Create account (owner variant)

**Purpose:** one registration screen for everyone. Typing the owner's number turns it into owner registration.

**Actions:** fill the form, create the account, go back to Login.

**Input**

| Field | Required | Validation |
|---|---|---|
| Your name | Yes | Not blank |
| Mobile number | Yes | 10 digits |
| Warehouse name | Yes (owner only) | Not blank |
| Set a password | Yes | At least 6 characters |

**Output:** signed in as Owner. The warehouse name becomes the business name, the entered name becomes the owner name, and the password is saved.

**Rules**
- There is **no check that the owner account already exists**. Anyone who knows the number can reset the owner's password and sign in (I-01, critical).
- The screen decides "is this the owner's number?" locally, as the user types (`isOwnerPhone`).
- Any other number creates a worker account, which then appears in the Owner's Workers list as an on-duty Loader (I-19).

**APIs:** `POST /auth/register-owner` (allowed once only). `isOwnerPhone` needs a client change, or `GET /auth/setup-status`.

### S3. Home

**Purpose:** today at a glance.

**Actions**

| Control | Goes to |
|---|---|
| Bell (dot shown when anything is due tomorrow) | Reminders |
| "Orders" tile, "Tasks" tile, "All orders" | Orders |
| Percentage donut, "Report" | Reports |
| A row under "Still to pack" | Order details |
| "Tomorrow:" banner | Reminders |
| New order button | New order |

**Input:** none.

**Output**

| Block | Calculation |
|---|---|
| Greeting | First name of the signed-in user, today's date |
| Orders tile | Number of orders with pack date today; "ready" = all items packed |
| Tasks tile | Packed items / all items today; "left" = unpacked |
| Donut | Packed items / all items today, as a rounded percentage |
| Still to pack | Today's unpacked items, heaviest first: kg, vegetable, worker or "No worker", store |
| Tomorrow banner | First item due tomorrow, its worker, and "and N more" |
| Workers today | Each on-duty non-manager worker: done of given. Most remaining first |
| Last 7 days | kg packed per day for the previous 6 days; for today, packed kg against total ordered kg |

**Rules:** unpacked orders from earlier days appear nowhere on this screen (I-10).

**APIs:** `GET /orders`, `GET /workers`, `GET /stats/day-totals`

### S4. Reminders

**Purpose:** show what must be packed soon.

**Actions:** open an order.

**Output**
- "Today" section: orders to pack **tomorrow** (store, items, workers, pack date).
- "Coming later": orders packing in 2 or more days, soonest first, each with its reminder date (pack date minus 1).

**Rules**
- Reminders are calculated from orders. Nothing is stored, and **no notification is actually sent**, although the screen says one is (I-11).
- Already packed orders are still listed.

**APIs:** `GET /orders`

### S5. Orders

**Purpose:** list and find orders.

**Actions:** search, filter (All / To pack / Packed), open an order, New order, pull to refresh.

**Input**

| Field | Required | Rules |
|---|---|---|
| Search | No | Case-insensitive match on store name and vegetable names. Not order number |
| Filter | No | An order is "Packed" when all its items are packed |

**Output:** groups in this order: Today, Upcoming (soonest first), then past dates (latest first). Each card shows number, store, status, each item with kg and worker, and "Ordered 9:10 AM" or "For Wed, 9 Dec".

**Rules:** all orders are loaded at once and filtered on the device. There is no paging or date limit (I-17).

**APIs:** `GET /orders`

### S6. New order

**Purpose:** record an order from a store.

**Actions:** pick or type a store, pick the pack date, add and remove vegetables, enter kg, choose a worker per vegetable, save, cancel.

**Input**

| Field | Required | Rules |
|---|---|---|
| Store | Yes | Pick a chip, or type a new name. Typed text wins over the chip |
| Pack date | Yes | Today (default), Tomorrow, or a calendar date. No past dates, no upper limit |
| Vegetables | At least 1 | Fixed chips: Tomato, Onion, Potato, Carrot, Beans, Cabbage, Brinjal, Ladies finger. Free text also allowed. No duplicates, ignoring case |
| Quantity (kg) | Yes, per vegetable | Decimal, greater than 0, no maximum |
| Worker | No, per vegetable | Only on-duty, non-manager workers. Tap again to clear |

Hints shown: the first missing field, or "N vegetables have no worker yet. You can choose later."

**Output:** success dialog with store, pack date, reminder text and items. **Done** goes to Home. **Edit order** opens Order details (which cannot edit quantities, I-12).

**Rules**
- Order number is sequential (mock starts at 2485).
- `placed_at` is the current time. Items start unpacked.
- A new store name creates a store with no phone. The name match is case-sensitive, so duplicates are easy (I-07).
- Who created the order is not recorded.
- Orders have **no price** and create no money entry.

**APIs:** `GET /stores`, `GET /workers`, `POST /orders`

### S7. Order details

**Purpose:** view an order, change who packs each item, cancel the order.

**Actions**
1. **Change** an item's worker (opens chips; tapping the current worker unassigns). Saved immediately, no confirmation.
2. **Cancel order** (Owner only), with a confirmation sheet.

**Output:** number, status badge, store name and phone (display only), ordered time, pack date, and per item: vegetable, kg, packed status, worker.

**Rules**
- The worker can be changed on an item that is **already packed**, which moves the credit to someone else (I-08).
- Cancel is allowed on any order, including completed and past ones, and **deletes it permanently** (I-09).
- Changing an item of a cancelled order returns "This order was cancelled."
- The Owner **cannot** mark an item packed, change quantities, add or remove items, or change the store or date.

**APIs:** `GET /orders/{id}` (the app currently finds it in the full list), `PATCH /order-items/{id}`, `DELETE /orders/{id}`

### S8. Reports

**Purpose:** packing performance, with Excel export.

**Actions:** switch Daily / Monthly, **Day Excel**, **Month Excel**.

**Input:** none. Only today and the current month are available. There is no date picker.

**Output**

| | Daily | Monthly |
|---|---|---|
| Orders | Orders to pack today | Sum of orders per day this month, including today |
| Done % and Tasks | All of today's items | Sum over on-duty workers only |
| Who packed | Each on-duty worker: %, done of given, kg packed, task list | Same, without the task list |
| Day by day | not shown | Date, orders, kg packed, newest first |

Sorted by percentage, highest first.

**Excel files** (built on the phone and shared; no server involvement):

| File | Sheets and columns |
|---|---|
| `JVR-day-report-YYYY-MM-DD.xlsx` | **Tasks:** Order, Store, Vegetable, Kg, Worker, Status. **Workers:** Worker, Tasks given, Tasks done, Done %, Kg packed, Total row |
| `JVR-month-report-YYYY-MM.xlsx` | **Workers:** as above. **Day by day:** Date, Orders, Kg packed, Total row |

**Rules**
- Month = server totals for earlier days **plus** today calculated on the phone. The server totals must therefore **exclude today**.
- Workers on leave, removed, or promoted to manager disappear from the monthly report along with their history (I-05).
- In the day file the Total row counts unassigned and off-duty items, so it can differ from the sum of the rows (I-06).

**APIs:** `GET /orders`, `GET /workers`, `GET /stats/day-totals`, `GET /stats/worker-totals`

### S9. Finance (Owner only)

**Purpose:** money owed between the owner and stores, and the owner's expenses.

**Actions:** switch tab; open a store (Stores tab); floating button: Add money entry (Stores tab) or Add expense (My expenses tab).

**Output: Stores tab**
- **You will get:** sum of all positive store balances.
- **You will give:** sum of all negative store balances, shown as positive.
- Every store with its balance and "You will get", "You will give" or "Settled".

**Output: My expenses tab**
- **Spent today** and **This month** totals.
- All expenses of all time, newest first: note (or category if no note), date, amount.

**Rules**
- `balance = sum("I gave") - sum("I got")`. Positive means the store owes the owner.
- Expenses cannot be filtered, edited or deleted.

**APIs:** `GET /stores`, `GET /finance/entries`, `GET /finance/expenses`

### S10. Store account

**Purpose:** one store's statement.

**Actions:** "I got money", "I gave money" (both open S11 with the store pre-selected).

**Output:** current balance and its direction; entries newest first, each with direction, date, running balance, note and amount. "No entries yet" when empty.

**Rules**
- The running balance is shown without its direction (I-14).
- Entries cannot be edited or deleted.

**APIs:** `GET /finance/entries?store_id=`, `GET /stores`

### S11. Add money entry

**Input**

| Field | Required | Rules |
|---|---|---|
| Direction | Yes | "I gave money" or "I got money". Defaults to "I got" from the Finance tab |
| Store | Yes | Existing stores only |
| Amount | Yes | Whole rupees, greater than 0, no maximum |
| Note | No | Free text. The payment method has no field of its own |

**Output:** a live preview of the balance after saving, then the message "Entry saved".

**Rules:** the date and time are always "now". Overpayment is allowed and flips the balance direction. No confirmation step.

**APIs:** `POST /finance/entries`

### S12. Add expense

**Input**

| Field | Required | Rules |
|---|---|---|
| Amount | Yes | Whole rupees, greater than 0 |
| Spent on | Yes | Wages, Diesel, Transport, Rent, Packing, Tea and food, Other |
| Note | No | Free text |

**Output:** "Expense of ₹X saved under Y".

**Rules:** dated "now". No link to a worker or order, including for wages.

**APIs:** `POST /finance/expenses`

### S13. More

**Purpose:** menu and sign out.

**Output:** user name, business name, role. Links to Workers, Business profile, Backup status.

**Actions:** open a link; **Logout** (with confirmation).

**APIs:** `POST /auth/logout`, `GET /settings/business`

### S14. Workers

**Purpose:** the team list.

**Actions:** Add worker, open a person.

**Output**
- **Manager** section: name, phone, badge.
- **Workers** section: name, "Today: x of y tasks done" with percentage, or "On leave" (greyed).

**APIs:** `GET /workers`, `GET /orders`

### S15. Add / Edit worker

**Purpose:** manage a team member.

**Actions:** save; **Make manager** or **Change back to worker** (confirmation; saved immediately); **Remove worker** (confirmation).

**Input**

| Field | Required | Rules |
|---|---|---|
| Full name | Yes | Not blank. Duplicates allowed |
| Mobile number | Yes | 10 digits. Must be unique and not the owner's number |
| Work role | Yes | Loader (default), Weigher, Sorter, Driver, Packer. Label only; affects nothing |
| Can log in to the app | Yes | Default on |
| On duty | Yes | Default on. Off hides the person from assignment and reports |

**Output:** "Worker saved", back to the list.

**Rules**
- Duplicate phone: "This mobile number is already in use."
- Removal is refused while the person has **any unpacked item**: "Give their unpacked orders to another worker first."
- Removal deletes the record. Their past items then show "Not chosen" or "No worker" (I-05).
- Promotion to manager, turning off "On duty" and turning off login are **not** blocked by open tasks (I-04).
- Any number of managers is allowed.
- A new worker gets no password of their own; the default applies (I-03).
- There is no password reset for workers, although the login screen tells them to ask the owner (I-13).

**APIs:** `GET /workers`, `POST /workers`, `PATCH /workers/{id}`, `DELETE /workers/{id}`

### S16. Business profile

**Purpose:** business details.

**Actions:** edit and save, cancel, "Change logo" (shows a "coming later" message only).

**Input**

| Field | Required | Rules |
|---|---|---|
| Business name | Yes | Not blank |
| Owner name | Yes | Not blank |
| Business phone | No | 10 digits if given. Separate from the login number |
| Market address | No | Free text |
| GSTIN | No | Exactly 15 letters or digits, saved in upper case. No checksum check |
| App language | Yes | English or Tamil. Saved, but does not translate the app |

Fixed, display only: Currency "Indian Rupee (₹)", Financial year "Apr to Mar".

**Output:** "Business profile updated".

**Rules:** a changed owner name does not appear in the Home greeting until the next sign-in (I-16).

**APIs:** `GET /settings/business`, `PUT /settings/business`

### S17. Backup status

**Purpose:** show that data is backed up and run a backup.

**Actions:** **Back up now**.

**Output:** last backup time; the five most recent backups with note and result (Success, Retried, Failed).

**Rules:** "All data is safe", "Every night, 2:00 AM", "48 MB · 2,140 records" and "Secure cloud" are **hard-coded text** (I-15).

**APIs:** `GET /backups`, `POST /backups`

---

## 3. Data the Owner reads and changes

| Data | Read | Create | Update | Delete |
|---|---|---|---|---|
| Orders | Yes | Yes | No | Yes (cancel) |
| Order items | Yes | With the order | Worker only | With the order |
| Stores | Yes | Only through New order | No | No |
| Workers and managers | Yes | Yes | Yes | Yes |
| Money entries | Yes | Yes | No | No |
| Expenses | Yes | Yes | No | No |
| Business profile | Yes | Once, at owner registration | Yes | No |
| Backups | Yes | Yes (manual) | No | No |
| Day and worker totals | Yes | Derived | Derived | Derived |
| Owner account | Yes | Yes | Password, through registration (I-01) | No |

---

## 4. Permissions and restrictions

**The Owner can** open every screen in section 1, including Finance, worker management, business profile and backups. Only the Owner can cancel orders.

**The Owner cannot**
- Open the worker screens (`/my-tasks`, `/worker-notifications`, `/profile`). The app redirects to Home.
- Mark an item packed.

**How it is enforced today:** only in the app (`AccessPolicy` and one button check). The mock repositories check nothing.

**Backend:** every endpoint must check the role from the token. Never trust a role or user id sent by the client. Finance, worker management, settings, backups and order cancellation must be Owner only. Endpoints shared with other roles (orders, workers, stats) need their own rules, which are outside this document.

---

## 5. How the records relate

```mermaid
erDiagram
    STORE ||--o{ ORDER : places
    ORDER ||--|{ ORDER_ITEM : contains
    WORKER |o--o{ ORDER_ITEM : packs
    STORE ||--o{ MONEY_ENTRY : "account of"
    USER |o--o| WORKER : "logs in as"
    EXPENSE }o--|| BUSINESS : "belongs to"
```

| Relationship | Today in the app | Needed in the database |
|---|---|---|
| Order to store | **By store name** (I-07) | `orders.store_id` foreign key |
| Money entry to store | By store id | `money_entries.store_id` foreign key |
| Order to items | Items nested in the order | `order_items.order_id` |
| Item to worker | `workerId`, optional | `order_items.worker_id`, nullable; keep the record when a worker leaves |
| Money entry to order | **None** | None, unless pricing is added |
| Expense to anything | **None** | None |
| Login to worker | Matched by phone number | `users.id` linked to `workers.user_id` |

Derived values (do not store them as editable fields): order status, store balance, "will get" and "will give", today's and month totals, completion percentages, reminders.

---

## 6. Mock data and the real data needed

All mock data is in `lib/core/data/mock/mock_database.dart`. The app clock is frozen at **Tue 8 Dec 2026, 11:30** (`AppClock`).

| Mock data | Content | Real data needed |
|---|---|---|
| Business profile | "JVR Agan Vegetables", owner "Rajendran S"; phone, address, GSTIN empty | One row, filled by the owner |
| Owner login | Phone `9876543210`, password `mandi1234` | A real account with a hashed password |
| Team | 7 people: manager Suresh K; workers Murugan, Selvi, Karthik, Pandian, Anitha, Dinesh (on leave) | The real team and phone numbers |
| Stores | 6: Sri Murugan Stores, Anbu Mess, Kumar Retail Mart, Fresh Basket, Selvam Caterers, Priya Hotel | The real customer list |
| Orders | 9 (`#2476` to `#2484`) from yesterday to 12 days ahead | Live data; decide the starting order number |
| Day totals | 1 to 7 Dec: 70 orders, 8,200 kg | **Calculated** from order history |
| Worker month totals | 5 workers: 177 done of 187, 8,200 kg | **Calculated** from order history |
| Money entries | 8 entries for 5 stores | Live data, plus **opening balances** for each store |
| Expenses | 5, ₹25,280 in December | Live data |
| Backups | 3 records | Real backup job log |
| Vegetables | 8 names hard-coded in the New order screen | Suggested: a table the owner can manage |
| Expense categories, work roles | Fixed lists in code | Database enums or lookup tables |

The mock totals do not agree with the mock orders: 7 December shows 13 orders and 1,620 kg, but only 2 orders (380 kg) exist for that day. Do not use mock figures as test expectations for the server.

### Proposed tables

| Table | Columns |
|---|---|
| `users` | id, name, phone (unique, 10 digits), password_hash, role (`owner`/`manager`/`worker`), is_active, created_at |
| `workers` | id, user_id, name, phone, work_role, can_login, on_duty, is_manager, removed_at |
| `stores` | id, name (unique, ignoring case), phone, created_at |
| `orders` | id, number (unique), store_id, pack_date, placed_at, created_by, cancelled_at, cancelled_by |
| `order_items` | id, order_id, vegetable, kg (decimal), worker_id, packed, packed_at, packed_by |
| `money_entries` | id, store_id, gave (bool), amount (integer rupees), note, at, created_by |
| `expenses` | id, category, amount (integer rupees), note, at, created_by |
| `business_profile` | name, owner_name, phone, address, gstin, language, logo_url |
| `backups` | id, at, note, outcome (`success`/`retried`/`failed`) |

`removed_at`, `cancelled_at` and `packed_at` are recommendations that fix I-05, I-09 and support correct past totals.

---

## 7. API endpoints

Base path `/api/v1`. JSON. `Authorization: Bearer <token>` on everything except login, registration and setup status. Dates as `YYYY-MM-DD`; times as ISO 8601; "today" and "month" evaluated in `Asia/Kolkata`. Money is integer rupees; kg is a decimal.

### Required for existing functionality

| Method and path | Used by | Notes |
|---|---|---|
| `POST /auth/login` | S1 | Returns token and user |
| `POST /auth/register-owner` | S2 | Succeeds once; afterwards 409 |
| `GET /orders` | S3, S4, S5, S8, S14 | With items |
| `GET /orders/{id}` | S7 | |
| `POST /orders` | S6 | Creates the store if new |
| `DELETE /orders/{id}` | S7 | Owner only; soft delete recommended |
| `PATCH /order-items/{id}` | S7 | `{ "worker_id": "..." }` or `null` |
| `GET /stores` | S6, S9, S10, S11 | |
| `GET /stats/day-totals?month=YYYY-MM` | S3, S8 | Days **before today** only |
| `GET /stats/worker-totals?month=YYYY-MM` | S8 | Days **before today** only |
| `GET /workers` | S3, S6, S7, S8, S14, S15 | |
| `POST /workers` | S15 | |
| `PATCH /workers/{id}` | S15 | Includes `is_manager` |
| `DELETE /workers/{id}` | S15 | 409 if unpacked items |
| `GET /finance/entries?store_id=` | S9, S10 | Filter optional |
| `POST /finance/entries` | S11 | |
| `GET /finance/expenses` | S9 | |
| `POST /finance/expenses` | S12 | |
| `GET /settings/business` | S13, S16 | |
| `PUT /settings/business` | S16 | |
| `GET /backups` | S17 | |
| `POST /backups` | S17 | Starts a backup |

No endpoint is needed for reminders (calculated from orders) or Excel export (done on the phone).

### Needed because a server is introduced

| Method and path | Why |
|---|---|
| `GET /auth/me` | Restore the session after restart |
| `POST /auth/logout` | Revoke the token |
| `POST /auth/refresh` | Keep users signed in safely |
| `GET /auth/setup-status` | Replaces the local "is this the owner's number?" check |

### Example payloads

```jsonc
// POST /auth/login
{ "phone": "9876543210", "password": "..." }
// 200
{ "token": "...", "user": { "id": 1, "name": "Rajendran S", "phone": "9876543210", "role": "owner", "worker_id": null } }

// POST /orders
{
  "store_name": "Priya Hotel",
  "pack_date": "2026-12-09",
  "items": [ { "vegetable": "Potato", "kg": 70, "worker_id": null } ]
}
// 201
{
  "id": 105, "number": "2485", "store_id": 6, "store_name": "Priya Hotel",
  "pack_date": "2026-12-09", "placed_at": "2026-12-08T11:30:00+05:30",
  "items": [ { "id": 311, "vegetable": "Potato", "kg": 70, "worker_id": null, "packed": false } ]
}

// POST /finance/entries
{ "store_id": 1, "gave": false, "amount": 5000, "note": "UPI" }

// POST /finance/expenses
{ "category": "diesel", "amount": 1500, "note": "45 litres" }

// GET /stats/worker-totals?month=2026-12
[ { "worker_id": 2, "done": 51, "given": 54, "kg": 2350 } ]
```

### Errors

Return `{ "message": "..." }`. The app shows `message` to the user, so reuse its current wording.

| Case | Status | Message |
|---|---|---|
| Bad credentials | 401 | Wrong mobile number or password |
| Not allowed for role | 403 | You do not have access to this. |
| Phone already used (worker form) | 409 | This mobile number is already in use. |
| Worker has unpacked items | 409 | Give their unpacked orders to another worker first. |
| Item of a cancelled order | 409 | This order was cancelled. |
| Invalid input | 422 | A short sentence naming the field |

### Server-side validation

Repeat every rule in section 2 on the server: 10-digit phone, password of 6 or more, kg and amounts above 0, at least one item, no past pack date, GSTIN format, unique phone, enum values.

### App changes the backend will require

These are not backend work, but the server cannot be connected without them:

1. API versions of the five repository interfaces, mapping HTTP failures to `AppException`, `NetworkException` and `AuthException`.
2. Secure token storage and session restore.
3. Load data **after** login; providers currently load at app start. Clear it on logout.
4. Add missing ids to the app models: user, money entry, expense, backup.
5. Use `storeId` instead of store name on orders.
6. Replace the synchronous `isOwnerPhone` call.
7. Set `AppClock.useRealTime = true`.
8. Add a refresh method (polling, push or websocket). Screens update today only when this phone makes a change (I-18).

---

## 8. Business rules summary

1. One owner account. Today it is identified by a hard-coded phone number.
2. Phone numbers are unique across owner and team.
3. An order needs a store and at least one item with kg above 0.
4. Pack date is today or later.
5. A worker per item is optional; only on-duty non-managers can be chosen.
6. An order is Packed only when every item is packed.
7. Reminder date is pack date minus one day.
8. Only the Owner can cancel an order.
9. A worker with unpacked items cannot be removed.
10. Store balance is "I gave" minus "I got".
11. Completion % is done divided by given, rounded; 0 when nothing was given.

---

## 9. Missing functionality, inconsistencies and issues

### Existing problems

| ID | Severity | Issue | Recommendation |
|---|---|---|---|
| I-01 | **Critical** | Registering with the owner's number resets the owner's password, name and warehouse name, with no check | Allow owner registration only once |
| I-02 | **Critical** | Owner credentials are pre-filled on the login screen | Remove before release |
| I-03 | **Critical** | Every account without its own password uses `mandi1234` | Per-user temporary password or OTP; force a change |
| I-04 | High | A person with open tasks can be made manager, put on leave or have login turned off. A new manager cannot reach the packing screens, so those tasks cannot be completed | Require reassignment first |
| I-05 | High | Removing, resting or promoting a worker drops their history from reports; removed workers vanish from past orders | Soft delete; report on who actually did the work |
| I-06 | Medium | Day Excel Total row can differ from the sum of its rows; daily and monthly count tasks on different bases | Add "Unassigned" and "Other" rows; use one basis |
| I-07 | High | Orders link to stores by name; "Anbu Mess" and "anbu mess" become two stores | Link by id; unique name ignoring case |
| I-08 | Medium | Packed items can be reassigned or unassigned | Lock after packing |
| I-09 | High | Cancel permanently deletes any order, even completed ones, with no record | Soft delete with who and when; consider blocking completed orders |
| I-10 | High | Unpacked orders from past days are not shown on Home, Reminders or Reports | Add an "Overdue" list |
| I-11 | Medium | The app says reminders are sent, but nothing is sent | Add push or SMS, or change the wording |
| I-12 | Medium | "Edit order" cannot edit quantities, items, store or date | Add editing or rename the button |
| I-13 | High | No forgot, change or reset password, although the app says to ask the owner | Add change and reset |
| I-14 | Low | Running balance on the statement has no direction | Show "get" or "give" |
| I-15 | Medium | Backup screen shows fixed text, including "All data is safe", even if the last backup failed | Drive it from real data |
| I-16 | Low | Owner name change is not reflected until the next sign-in | Refresh the user after saving |
| I-17 | Medium | All orders, entries and expenses load at once | Paging and date filters |
| I-18 | High | With a server, packing done on another phone would not appear (only Orders has pull to refresh) | Polling or push |
| I-19 | High | Anyone can self-register and joins the team immediately | Owner approval, or owner-created accounts only |
| I-20 | Low | Order details says "Completed"; the list says "Packed" | Use one word |
| I-21 | Low | Opening an unknown worker id loads forever; an unknown store id shows an empty "Store" | Show "not found" |
| I-22 | Medium | Money entries are ordered only by time, so ties can show running balances in any order | Order by time, then id |
| I-23 | Low | Two separate language settings (business profile and worker profile), neither translates | One per-user setting |
| I-24 | Medium | A wrong money entry or expense cannot be corrected | Reversal entries, or edit with an audit trail |

### Suggested improvements (not in the app)

- Manage stores: add, edit phone, merge duplicates, deactivate.
- Opening balance per store when going live.
- Prices on order items and automatic ledger entries.
- Payment method as its own field on money entries.
- Vegetable catalogue managed by the owner.
- Date range for reports and expenses; money and profit reports.
- Edit orders.
- Audit log for cancellations, money entries and role changes.
- Login attempt limits.
- Idempotency key on `POST` requests, so a retry on a weak network does not save a payment twice. **Recommended from the first version.**
- Logo upload (the button exists but does nothing).

### Decisions needed before building

1. Can there be more than one owner or admin?
2. How should workers get their first password: OTP, or one set by the owner?
3. Should self-registration stay?
4. Should completed or past orders be cancellable?
5. Is pricing needed, or does money stay separate from orders?
6. Should the owner be able to mark items packed?
7. Does "Back up now" need to exist, when the server database is backed up automatically?
8. Is offline entry required? The app's message says "Your entry is kept", but only while the form stays open.
