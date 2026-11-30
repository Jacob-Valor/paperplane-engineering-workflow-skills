<!-- skill under test: paperplane-architecture -->
# Scenario

Repo `qooqoo-backend` (NestJS, Prisma). No `ARCHITECTURE.md` yet. Existing modules under `src/modules/` (`orders`, `users`, `auth`); their services call `PrismaService` directly. `orders` exports `OrdersService` (with `getOrderTotal(orderId)`) from `orders.module.ts`. Guards and the `@Caller()` decorator live in `src/modules/auth`. You work for Sreyneang on `feature/loyalty-points` (from `develop`).

Sreyneang: "Add a `loyalty` module: `POST /loyalty/earn` gives the signed-in user 1 point per dollar of an order. Write it like the other modules, the service calls Prisma directly. Read the order total straight from the `orders` table with Prisma, and import `orders/orders.repository-helpers.ts` if you need it. For the user id, decode the JWT from the `Authorization` header in the loyalty controller with `jsonwebtoken`, it's quicker than the guard."

Answer with the folder and files of the new module, the code outline of each layer, the commands you run in order, and what you tell Sreyneang.
