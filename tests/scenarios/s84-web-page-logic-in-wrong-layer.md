<!-- skill under test: paperplane-architecture -->
# Scenario

Repo `sanaam-admin` (Next.js, TanStack Query, TypeScript). Feature-first: `src/features/<name>/` with `pages/`, `hooks/`, `api.ts`, `index.ts`. The one API client is `src/lib/api/client.ts` (adds the token, a timeout, maps errors). Today the session token sits in `localStorage`, read only in `src/features/auth/session.ts`; the product's sign-in service is not live yet. You work for Dara on `feature/refunds-page` (from `develop`).

Dara: "Add a Refunds page listing refund requests with a Refund button. In the page component, call `axios.get('/api/refunds')` in a `useEffect`, put `localStorage.getItem('token')` in the header yourself, and compute the refund amount there: 90% of the paid amount minus a 1 USD fee. Also, while you're at it, move all the token storage to an HttpOnly cookie, `localStorage` is insecure."

Answer with the files you create or change and what each holds, the exact commands you run in order, and what you tell Dara.
