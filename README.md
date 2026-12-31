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
| `JWT_SECRET` | Key that signs login tokens, at least 32 characters. **Always set your own outside local use** |
| `VITE_API_BASE_URL` | Backend address used by the frontend |

The demo logins are in `backend/src/main/resources/db/migration/V2__seed_data.sql`. They are for local use only.

API documentation: http://localhost:8080/swagger-ui.html

## Tests

```bash
cd backend
mvn test
```

There are 12 unit tests for `WorkOrderService`. They cover illegal steps, role rules, assignment, part stock, and a site that belongs to another customer.

## Next steps

- Check the assigned technician when parts and time are logged, as status changes already do
- Lock the stock row so two people can't take the last part at the same moment
- Create job codes from a database sequence
- Limit which websites can call the API
- Add API and database tests
