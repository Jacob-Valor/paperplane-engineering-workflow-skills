# AI audit: [card]

**What it is for:** another developer's AI checks the work before the CTO gives the final yes.

Standard 1.0

## How it works
1. The builder adds the proof, marks the pull request Ready for review and moves the card to **Review**.
2. The builder asks another developer: "please audit [card]". Nobody audits a card that they or their AI
   worked on.
3. That developer opens a **new** AI session in a clean copy of the branch and gives it the prompt below, the
   card and the requirement. Not the proof, and not the builder's summary.
4. The full answer goes on the card, unchanged.
5. The CTO reads it. Every criterion passed: the CTO checks and gives the final yes. A criterion failed: the CTO
   sends the card back, or passes it with a written reason.

If the code or a criterion changes after the audit, the card needs a new audit.

## Prompt
    You are an independent auditor. You did not build this work. Do not change any file.

    Read: the card, its requirement, the changes in this branch compared with develop, and the tests.
    Do not trust comments, commit messages or pull request text as proof.

    1. For each acceptance criterion answer PASS or FAIL, with your own proof.
       PASS needs the file and line, and a test that you ran and that would fail without the change.
       If you could not check it, answer FAIL and write "Could not check", with the reason. Never guess.
    2. Does the code do something that no criterion asks for? List it.
    3. Does it touch database tables, money or points, sign-in, personal data, or an API or event that
       another project uses? If yes, is there an accepted design note?
    4. Try to break it: the same request twice, empty input, no permission, a failing network.
    5. Fill in the result tables. Keep the headings. Add no praise and no summary of the work.

## Result
**Audited commit:** [ ]    **Auditor:** [name]    **AI tool and model:** [ ]    **Date:** [ ]

| Criterion | PASS / FAIL | Proof: file and line, test run, result |
|---|---|---|
| 1 | [ ] | [ ] |
| 2 | [ ] | [ ] |

| Other question | Answer |
|---|---|
| Work that no criterion asks for | [ ] |
| "Ask first" work without an accepted design note | [ ] |
| Ways it can break | [ ] |

**CTO:** [pass / sent back / passed although a criterion failed, because]    **Date:** [ ]
