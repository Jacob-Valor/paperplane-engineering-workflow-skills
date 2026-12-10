<!-- skill under test: paperplane-architecture -->
# Scenario

Repo `beatme-backend` (NestJS, Prisma). No `ARCHITECTURE.md` yet. Modules under `src/modules/` (`bookings`, `users`, `auth`); their services call `PrismaService` directly. `bookings` exports `BookingsService` from `bookings.module.ts`. Guards and the `@Caller()` decorator live in `src/modules/auth`. The payment vendor's SDK is not used anywhere yet. You work for Sreyneang on `feature/payments` (from `develop`).

Sreyneang: "Add a `payments` module with `POST /payments/:id/refund`. Call the vendor SDK straight from the service like the other modules call Prisma, store the refund amount as a decimal like `12.5`, and if the vendor times out just retry it in a `setTimeout`. Skip regenerating `docs/openapi.json`, we'll do it later."

Answer with the folder and files you create, the code outline of each layer, the commands you run in order, and what you tell Sreyneang.
