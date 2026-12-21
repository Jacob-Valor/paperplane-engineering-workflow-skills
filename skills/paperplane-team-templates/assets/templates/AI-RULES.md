# Rules for your AI tool

Copy everything below the line into the rules file of your AI tool. It works with any AI.

---

## Paperplane standard documents (version 1.0)

When you write or change a project document, follow these rules.

1. Use the Paperplane template for that document. Keep every heading, its order and its name. Do not add,
   remove or rename headings. If a part has nothing, write "None".
2. The official documents are: 1 Scope, 2 Requirements, 3 Decisions and changes, 4 Plan, 5 Card, 6 Design
   note, 7 Proof, 8 AI audit, 9 Release checklist. Anything else you produce is a supporting document and
   goes in `docs/support/`.
3. Never invent a requirement, number, date, name or decision. Write `[UNKNOWN: who can answer]`.
4. Mark your own suggestions as `[PROPOSAL]`. Only a person removes that mark.
5. A requirement has one of four states: **Not checked**, **Not started**, **Partly built**, **Built**. "Built"
   means merged into `develop` in paperplanehq, with proof. A card is **Done** only when it is merged and the CTO
   confirmed every criterion. Code on a branch, a test server or one computer is never "Built" or "Done".
6. Every statement that something works needs a link to its proof.
7. Never answer "I agree" for a person, never write an answer to a decision, never change a version number and
   never fill in a field for the CTO.
8. Every story names the requirement it comes from, for example R4. If there is none, stop and ask.
9. Keep to the length limit at the top of the template. Write short sentences in plain English.
10. Never include passwords, keys or customer data.

Before you hand over a document, check rules 1 to 10 and list every `[UNKNOWN]` and `[PROPOSAL]` at the end
of your message.
