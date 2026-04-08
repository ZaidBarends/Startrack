# Freelancer Toolkit

Rails 8 foundation for the Freelancer Toolkit (client management, projects, invoicing, contracts, and expenses).

## Implemented so far

- Core domain models and migrations for accounts, users, clients, projects, invoices, invoice line items, contracts, contract templates, and expenses.
- Dashboard landing page with entity counts and navigation links.
- Working CRUD flows for clients, projects, and invoices.
- Routes and placeholder controllers/views for contracts and expenses.
- Docker Compose setup for `web` + `postgres` development.

## Local setup

1. Install dependencies:

	```bash
	bundle install
	```

2. Configure environment:

	```bash
	cp .env.example .env
	```

3. Start PostgreSQL (choose one):

	- Local PostgreSQL service on port `5432`, or
	- Docker Compose:

	  ```bash
	  docker compose up -d db
	  ```

4. Prepare the database:

	```bash
	POSTGRES_HOST=127.0.0.1 POSTGRES_PORT=5433 POSTGRES_USER=postgres POSTGRES_PASSWORD=postgres POSTGRES_DB=startrack_zaid_development POSTGRES_TEST_DB=startrack_zaid_test bin/rails db:prepare
	```

5. Run the app:

	```bash
	bin/dev
	```

6. Run tests (auto-starts Docker DB when needed):

	```bash
	bin/test
	```

## Notes

- This environment currently does not have a running PostgreSQL service, so migrations/tests were not executable inside this session.
- Next implementation milestone: contract and expense full CRUD + invoice line item editor + payment workflow wiring.

## Google Calendar setup

Set the following environment variables before using Calendar sync:

```bash
GOOGLE_OAUTH_CLIENT_ID=your-client-id
GOOGLE_OAUTH_CLIENT_SECRET=your-client-secret
GOOGLE_OAUTH_REDIRECT_URI=http://localhost:3000/google_calendar_connection/callback
```

In Google Cloud OAuth settings, register the callback URL exactly as:

```text
http://localhost:3000/google_calendar_connection/callback
```

Behavior in this implementation:

- App-created events sync to Google on create/update/delete when connected.
- Manual import is available from the Calendar page and supports a custom date range.
- Conflict policy is local-wins during manual import; task-linked events are never overwritten by imported Google changes.

## Phase 8 operations

- Backfill legacy lifecycle fields for contracts/invoices:

	```bash
	bin/rails phase8:backfill_lifecycle
	```

- Check staged rollout flag alignment (`internal`, `canary`, `full`):

	```bash
	bin/rails "phase8:rollout_report[internal]"
	```

- Capture post-release KPI summary for last N days (default `7`):

	```bash
	bin/rails "phase8:capture_metrics[14]"
	```
