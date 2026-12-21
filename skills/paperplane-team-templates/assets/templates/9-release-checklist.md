# Release checklist: [project], [YYYY-MM-DD]

**What it is for:** the last look before real users get it.

Standard 1.0. The developer fills it in. The CTO decides.

**Cards in this release:** [list]    **Version (commit or tag):** [ ]    **For:** [testers / all users]

One "No" is enough to wait.

## 1. It works
| No. | Check | Yes / No / Not needed, and why | Proof |
|---|---|---|---|
| 1 | Every card is Done: merged and confirmed by the CTO | [ ] | [ ] |
| 2 | Tested on UAT like a customer | [ ] | [ ] |
| 3 | Mobile: tested on iOS **and** Android | [ ] | [ ] |

## 2. It is safe
| No. | Check | Yes / No / Not needed, and why | Proof |
|---|---|---|---|
| 4 | Security check passes: no critical or high problem, no keys in the build | [ ] | [ ] |
| 5 | Test accounts, test data and developer tools are not in it | [ ] | [ ] |
| 6 | Settings and secrets for production are in place | [ ] | [ ] |

## 3. We can go back
| No. | Check | Yes / No / Not needed, and why | Proof |
|---|---|---|---|
| 7 | The database change was tried on a copy | [ ] | [ ] |
| 8 | There is a backup, and a restore was tested | [ ] | [ ] |
| 9 | We know how to go back, and tried it | [ ] | [ ] |

## 4. People are ready
| No. | Check | Yes / No / Not needed, and why | Proof |
|---|---|---|---|
| 10 | Someone gets an alert when it breaks: [name] | [ ] | [ ] |
| 11 | Legal, privacy, prices and store rules are answered | [ ] | [ ] |
| 12 | Other projects that depend on it are ready | [ ] | [ ] |
| 13 | Texts are checked by a person in every language | [ ] | [ ] |

## 5. Decision
**Known problems we accept:** [ ]
**How we turn it off quickly:** [ ]

**CTO decision:** [Go / No go]    **Reason:** [ ]    **Date:** [ ]
