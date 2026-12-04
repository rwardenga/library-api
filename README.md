# Library API

A JSON API for library staff to manage books, borrowings and returns. It sends readers email reminders before and on the due date.

Ruby 4.0 · Rails 8.1 (API-only) · PostgreSQL 18 · Solid Queue

## Quick start

```bash
docker compose up
```

That starts:

| Service | What it does |
|---|---|
| `db` | PostgreSQL 18 (exposed on host port **5433**, so it doesn't clash with a local PostgreSQL) |
| `web` | The API on http://localhost:3000. Creates, migrates and seeds the database on first boot. |
| `worker` | Solid Queue (`bin/jobs`): runs background jobs and the daily reminder schedule |

Once `web` is healthy:

- **API docs (Swagger UI):** http://localhost:3000/api-docs. Try every endpoint from the browser.
- **Email previews:** http://localhost:3000/rails/mailers
- **Health check:** http://localhost:3000/up

### Seed data

Readers have no API endpoints (the task doesn't ask for reader management), so they come from `db/seeds.rb`:

| Card number | Reader |
|---|---|
| 100001 | Anna Nowak |
| 100002 | Piotr Wiśniewski |
| 100003 | Katarzyna Wójcik |
| 100004 | Tomasz Kamiński |
| 100005 | Magdalena Lewandowska |

There are also six books (`000001`–`000006`) and a few borrowings, so the reminders can be seen at once: one book due in 3 days, one due today, one due later and one already returned.

### A short tour

```bash
# Books with their availability (paginated)
curl localhost:3000/api/v1/books

# Add a book
curl -X POST localhost:3000/api/v1/books -H 'Content-Type: application/json' \
  -d '{"serial_number": "123456", "title": "The Cyberiad", "author": "Stanisław Lem"}'

# Borrow it
curl -X POST localhost:3000/api/v1/borrowings -H 'Content-Type: application/json' \
  -d '{"serial_number": "123456", "card_number": "100004"}'

# A book with its full borrowing history
curl localhost:3000/api/v1/books/123456

# Return it (use the borrowing id from the borrow response)
curl -X PATCH localhost:3000/api/v1/borrowings/<id>/return

# Delete a book
curl -X DELETE localhost:3000/api/v1/books/123456
```

### Email reminders

Reminders are sent daily at 08:00 (Europe/Warsaw). To send them now instead of waiting:

```bash
docker compose exec web bin/rails runner Borrowings::SendRemindersJob.perform_now
docker compose logs worker | grep -A15 "MailDelivery::Log"
```

No real emails are sent: each email (from, to, subject, text body) is written to the log. Preview the rendered emails at http://localhost:3000/rails/mailers.

### Tests and checks

```bash
docker compose exec web bundle exec rspec   # test suite
docker compose exec web bin/ci              # RuboCop, bundler-audit, Brakeman, RSpec
```

With Ruby 4.0.10 installed locally, run `DB_PORT=5433 bin/ci` against the compose database. The same checks run on GitHub Actions.

## API

All endpoints are under `/api/v1`. Books and readers are identified by their six-digit business numbers, never by internal ids.

| Method | Path | |
|---|---|---|
| `GET` | `/books?page=&limit=` | Books with status (`available` / `borrowed`) and the current borrowing |
| `POST` | `/books` | Add a book |
| `GET` | `/books/:serial_number` | A book with its full borrowing history (dates, reader) |
| `DELETE` | `/books/:serial_number` | Delete a book (soft delete, see below) |
| `POST` | `/borrowings` | Borrow a book: `{ serial_number, card_number }` |
| `PATCH` | `/borrowings/:id/return` | Return a book |
| `GET` | `/borrowings?active=&page=&limit=` | Borrowings, newest first, optionally only active or only returned |

The full contract, with request and response schemas and every error response, is in Swagger UI. It is generated from the request specs (rswag), so it can't drift from the code.

### Errors

Every error uses the [RFC 9457 Problem Details](https://www.rfc-editor.org/rfc/rfc9457) format (`application/problem+json`). That includes unknown routes, malformed JSON and unexpected 500s:

```json
{
  "type": "book-already-borrowed",
  "title": "Book already borrowed",
  "status": 409,
  "detail": "Book 000002 is already borrowed (due on 2027-01-03).",
  "instance": "/api/v1/borrowings",
  "request_id": "7c9e6679-7425-40de-944b-e07fc1f90ae7"
}
```

- **`type`** is a stable identifier for clients to branch on: `validation-error`, `not-found`, `bad-request`, `book-already-borrowed`, `book-currently-borrowed`, `borrowing-already-returned`, `conflict`, `internal-server-error`.
- **`request_id`** is also in the `X-Request-Id` response header and prefixes every log line of that request. A client may send its own `X-Request-Id` to trace a call end to end. To find a failed request: `docker compose logs web | grep <request_id>`.
- **Validation errors** list every invalid field, with a JSON Pointer and a stable code:

```json
"errors": [
  { "pointer": "/serial_number", "code": "invalid",      "detail": "is in invalid format" },
  { "pointer": "/title",         "code": "invalid_type", "detail": "must be a string" },
  { "pointer": "/author",        "code": "missing",      "detail": "is missing" }
]
```

## Design decisions

**Business numbers are strings.** Serial and card numbers are six-digit strings (`"012345"`), so leading zeros survive. Their format is checked by the input contract, the model and a database CHECK constraint.

**Status is derived, never stored.** A book is borrowed exactly when it has a borrowing with `returned_at IS NULL`. There is no `borrowed` flag that could drift out of sync.

**The database guarantees the invariants.** Validations give friendly errors, but only the database is safe under concurrency and against code that bypasses the model:
- NOT NULL, CHECK (formats, lengths, `returned_at >= borrowed_at`), foreign keys;
- unique serial and card numbers, and emails unique case-insensitively (`lower(email)`);
- **at most one active borrowing per book**: a partial unique index `UNIQUE (book_id) WHERE returned_at IS NULL`.

**Concurrency.** Borrowing, returning and deleting a book all lock the book row (`SELECT … FOR UPDATE`), so they are serialized per book: two simultaneous borrows, a borrow racing a delete, or two returns of the same borrowing. The partial unique index is the last line of defense: if it fires, the API still answers `409 book-already-borrowed`. A serial number taken by a concurrent `POST /books` is reported as the usual `422 taken`.

**Three layers of validation, each with its own job:**
1. **dry-schema contracts** check the shape and types of the request. AR would silently cast `123` or `{}` into a string. The contract's output is also the mass-assignment allowlist, used instead of strong parameters, because `permit` would silently drop non-scalar values and hide the type error.
2. **Model validations** hold the business rules (format, length, uniqueness) and apply to every write path: API, console, seeds.
3. **Database constraints** are the safety net described above.

Validation error codes form one vocabulary whichever layer found the error: dry-schema predicates are mapped to Rails error types (`key?` → `missing`, `filled?` → `blank`, `format?` → `invalid`, type checks → `invalid_type`).

**Errors are domain exceptions.** Each error class declares its problem `type`, and inherits the HTTP status from its parent unless it sets one: `Borrowings::BookAlreadyBorrowedError < ApiError::Conflict` declares only `problem type: "book-already-borrowed"` and answers 409. Services raise them. A single `rescue_from` renders them, and `ApiError.from_exception` is the one place that maps framework exceptions. A custom `exceptions_app` gives errors outside controllers (routing, malformed JSON, unhandled 500s) the same format. 500s never expose internals, only the `request_id`.

**Thin controllers, services for business logic.** `Books::Create`, `Books::Discard`, `Borrowings::Create`, `Borrowings::Return` and `Borrowings::SendReminders` hold the rules. Controllers validate input, call a service and render an Alba resource. A separate action or operation object per endpoint was considered and left out on purpose: the controller actions are 3–7 lines of HTTP glue (contract, lookup, service call, render), and each such object would be a one-to-one wrapper with no second caller. It becomes worth it once an endpoint orchestrates several steps or the same operation gets another entry point (CLI, import, GraphQL).

**Deleting a book is a soft delete.** A book's borrowing history is part of the record the spec asks to keep, and it is also the reader's history. `DELETE` sets `discarded_at`: the book disappears from the list and from `GET`, but its history stays. A borrowed book can't be deleted (409). **Serial numbers are never reused**, even after deletion. They identify a physical copy, the same way a library's accession numbers are never reassigned, and a "lost" book that turns up later must not collide with a new one.

**Due dates are calendar days in the library's time zone.** `due_on = borrowed_at.to_date + 30` in Europe/Warsaw, stored as a `date`. It is stored rather than computed, because it is a fact fixed at borrowing time (a future rule change or a renewal won't rewrite it) and the reminder query can use an index on it.

**Reminders:**
- A daily Solid Queue job sends `due_soon` for active borrowings due in the next 1–3 days, and `due_today` for those due today.
- **At most once:** each reminder is claimed with an atomic `UPDATE … WHERE <kind>_reminder_sent_at IS NULL` before it is enqueued, so overlapping runs never send duplicates.
- **Catch-up:** the 1–3 day window means a missed run (e.g. worker down) still sends the reminder the next day. The email states the actual date rather than "in 3 days".
- **Late returns:** emails are delivered asynchronously, so the mailer skips the email if the book came back in the meantime.
- **No Redis:** Solid Queue keeps jobs in PostgreSQL, so the stack stays at one database server.

**Emails are logged, not sent.** A small custom delivery method (`MailDelivery::Log`) writes the payload to the log, and `docker compose logs` shows it. Mailer previews show the rendered HTML and text versions.

## Beyond the spec

- **Soft delete with kept history**, explained above. Deleting history would destroy exactly the data the spec asks to track.
- **Pagination** (`?page=&limit=`, at most 100 per page) on the lists. A real catalog doesn't fit in one response.
- **`GET /borrowings?active=true`** answers "what is out right now?" across all books, which staff need daily.
- **Reminders that survive a missed day and never duplicate**, explained above.
- **Problem Details everywhere, with field pointers**, so a client can map errors to form fields.
- **OpenAPI docs generated from the tests**, plus CI (GitHub Actions and `bin/ci`), N+1 guards in the request specs, and tests that the database constraints hold when validations are bypassed.

## Limitations and ideas for improvement

- **Authentication and authorization** are omitted, as the task allows. Next steps: staff accounts (e.g. Rails 8 authentication or OAuth), roles, and an audit trail of who borrowed or returned what.
- **Overdue handling:** after the due date there are no more reminders. Overdue notices, fines or blocking readers with overdue books would be natural next steps.
- **Renewals and reservations** would mean extending `due_on` (and resetting the reminder flags) and keeping a hold queue per book.
- **Reader management API.** Readers come only from seeds.
- **Six-digit numbers** cap the catalog at 999,999 copies and assume a single branch. Merging libraries would need a branch prefix or a wider format.
- **Reminder delivery is at-most-once.** If enqueueing fails right after a reminder is claimed, that email is skipped. For guaranteed delivery, enqueue in the same transaction as the claim (a transactional outbox, or Solid Queue in the primary database).
- **Emails:** English only, with plain templates. A real deployment needs SMTP or a provider, I18n and branded layouts.
- **Docker setup** is for development and review: it runs the development environment and the container runs as root. Production would use a multi-stage image, a non-root user, `RAILS_ENV=production` and secrets from the environment.
- **Pagination** is offset-based, which is fine for a catalog. Keyset pagination would be the choice for very large or fast-changing tables.
