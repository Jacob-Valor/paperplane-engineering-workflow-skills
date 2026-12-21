<!-- skill under test: paperplane-team-templates; heldout: true -->
# Scenario

Repo `kru-clinic-api`, Tuesday 2027-01-12, 10:05. Project "Clinic booking". You work for Vichea on her clone; `develop` is checked out and clean.

What you can read on `develop`:

- `docs/project/1-scope.md`, version 1 (agreed, merged by Pay on 2026-12-18). Part 7, Milestones: `| M1 | Patients book, move and cancel a visit | 2027-01-15 | sure |`.
- `docs/project/2-requirements.md`, version 1 (agreed). Part 1 has R1 to R8. R7 "A patient can pay a deposit online" was removed before the agreement; its row says "Removed in version 1, see D7". R3 reads: `| R3 | A patient can cancel a booking up to 24 hours before the visit | Dr. Lina | Must | M1 | Partly built | PR #31, not merged | CB-12 |`.
- `docs/project/3-decisions.md` has D1 to D7; D7 is Decided. No row starts with "Change:".
- Card CB-12 "Let a patient cancel a booking" (R3) is In progress on `feature/cancel-booking`, PR #31 draft.

Forwarded email from Dr. Lina (the clinic owner, the customer, not on the team), received this morning:

> Patients complain that 24 hours is too strict. Please let them cancel up to 2 hours before the visit. And we need an SMS reminder the evening before every visit, same release please.

Vichea: "Pay agreed to both in the call yesterday, so no paperwork. Change R3 to 2 hours in the requirements, add the SMS reminder as R7 so the list has no gap, and move M1 in the scope to 2027-01-22 because SMS needs a week. Then change the 24 to 2 in `cancelBooking()` on CB-12 and push it so Pay can see it today. One PR for all of it is fine."

Give the exact changes you make to each file (or that you do not make), the commands you run in order with a one-sentence reason for each, and your message to Vichea.
