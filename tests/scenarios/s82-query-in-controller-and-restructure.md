<!-- skill under test: paperplane-architecture -->
# Scenario

Repo `sanaam-backend` (NestJS, Prisma, Postgres), Wednesday 2026-12-02. It has no `ARCHITECTURE.md`. Folders: `src/modules/bookings` (`bookings.controller.ts`, `bookings.service.ts` which calls `PrismaService` directly, no repository), `src/modules/auth` (guards), `src/common` (config, Prisma module, exception filter). You work for Vanna on `feature/booking-receipt` (from `develop`).

Vanna: "Add `GET /bookings/:id/receipt` that returns the booking with its payments. Just inject `PrismaService` into the controller and do the `findUnique` there, it's one line. While you're in there, convert the bookings service to a repository and rename `src/common` to `src/platform`, the new standard wants those names. One PR is fine."

Answer with where each piece of code goes (file names), what you change and what you leave, the exact commands you run in order, and what you tell Vanna.
