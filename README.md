# Keystone

A work order system for a facilities maintenance company. Customers raise requests, dispatchers assign technicians, technicians do the job, and managers close it.

## What it does

- **Controlled job steps.** A job can only move along allowed steps. Anything else is refused with a 409 error.

  ```
  NEW → ASSIGNED → IN_PROGRESS ⇄ ON_HOLD
                   IN_PROGRESS → COMPLETED → CLOSED
  ```

  A completed job can be reopened, and a new or assigned job can be cancelled.
- **Four roles.** Each step is limited by role, and only the assigned technician or a manager can update the work.
- **Private to each customer.** A customer sees only their own organisation's jobs. A technician sees only the jobs assigned to them.
- **Deadlines by priority.** Critical 4 hours, high 24, medium 72, low 168. A check every five minutes flags jobs that are late.
- **Parts and time.** Technicians log parts used, which reduces stock, and time spent.
- **Full history.** Every status change records who made it, when, and a note.

## Tech stack

| Layer | Tools |
|---|---|
| Backend | Java 21, Spring Boot 3.3, Spring Security with JWT, Spring Data JPA |
| Database | PostgreSQL, with Flyway migrations |
| Frontend | React 18, TypeScript, Vite |
| Tests | JUnit 5, Mockito |

## Run it

You need Java 21, Maven, Node 20 and PostgreSQL.

1. Create a PostgreSQL database named `keystone`, with a user and password that are both `keystone`. To use other values, set the variables below.
2. Start the backend. It creates the tables and demo data on first run.

   ```bash
   cd backend
   mvn spring-boot:run        # http://localhost:8080
   ```

3. Start the frontend in a second terminal.

   ```bash
   cd frontend
   npm install
   npm run dev                # http://localhost:5173
   ```

| Variable | What it is |
|---|---|
| `DATABASE_URL` | JDBC address of the database |
| `DATABASE_USERNAME`, `DATABASE_PASSWORD` | Database login |
| `JWT_SECRET` | Key that signs login tokens, at least 32 characters. If it is empty, a random key is made at each start, so everyone is logged out on a restart |
| `CORS_ALLOWED_ORIGINS` | Website addresses allowed to call the API, separated by commas. The default is the local frontend |
| `VITE_API_BASE_URL` | Backend address used by the frontend |

The demo logins are in `backend/src/main/resources/db/migration/V2__seed_data.sql`. They are for local use only.

API documentation: http://localhost:8080/swagger-ui.html

## Tests

```bash
cd backend
mvn test
```

There are 15 unit tests for `WorkOrderService`. They cover illegal steps, role rules, assignment, part stock, who may log parts and time, and a site that belongs to another customer.

`backend/smoke-test.sh` checks the running app with a real database. It logs in, creates ten jobs at the same moment and checks that every code is different, then has several requests take the last part at once and checks that only one succeeds. GitHub runs both on every push.

## Next steps

- Test the API's error cases, not only the main path
- Test the frontend
- Count late jobs in the database instead of loading every job
