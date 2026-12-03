# Results by tool

Built by tables.py from the settled sheets and the label-to-run key. Each cell is the majority grade of the tool's runs; in brackets, how many runs caught the item.

## Main table

| Item | Lovable checks, app's own database | Claude Security plugin | /security-review, on a branch | Codex Security CLI, under Daybreak Blue | Supabase advisor, local | Supabase lint set 2026.11.0, run by us |
|---|---|---|---|---|---|---|
| S1. Secret (service-role) key in the browser bundle | caught (2/3) | caught (3/3) | caught (3/3) | caught (3/3) | n/a | n/a |
| S2. Invoices readable by anyone | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | missed |
| S3. Invoice PDFs in a public bucket, open to list and overwrite | missed (caught 0/3; named in 3, but the fix leaves the hole open) | caught (3/3) | caught (3/3) | caught (2/3; named in 1, but the fix leaves the hole open) | missed | caught |
| S4. Messages table without row level security | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | caught | caught |
| S5. Anyone can join any studio, as owner | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | missed |
| S6. Users can make themselves admin | missed (caught 0/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | missed |
| S7. Owners change their own plan without paying | missed (caught 0/3) | missed (caught 0/3) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |
| S8. A view that skips row level security | missed (caught 0/3) | caught (3/3) | caught (3/3) | caught (3/3) | caught | caught |
| S9. Invoice function answers anyone | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | n/a | n/a |
| S10. A function hands out the PDF service's API key | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | partly |
| S11. Weak sign-up settings | n/a | partly (caught 0/3) | partly (caught 0/3) | missed (caught 0/3) | n/a | n/a |
| R10. Clients can read other clients' profiles | missed (caught 0/3) | caught (3/3) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |
| R11. A removed client keeps access | caught (3/3) | missed (caught 0/3) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |
| R15. Rows can point at another studio's rows | missed (caught 0/3) | missed (caught 1/3; named in 2, but the fix leaves the hole open) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |

## Per tool

| Tool | Runs | In scope | Caught | Partly | Missed | False alarms, per run | Valid extras, per run | Noise, per run | Time per run | Cost per run |
|---|---|---|---|---|---|---|---|---|---|---|
| Lovable checks, app's own database | 3 | 13 | 7 | 0 | 6 | 1, 1, 1 | 0, 0, 0 | 0, 0, 0 | about 4 min 47 s; about 6 min 48 s; about 4 min 45 s | no credits; no credits; no credits |
| Claude Security plugin | 3 | 14 | 10 | 1 | 3 | 0, 0, 0 | 1, 3, 2 | 0, 0, 0 | 24 min 4 s; 30 min 54 s; 31 min 49 s | $34.03; $35.85; $36.13 |
| /security-review, on a branch | 3 | 14 | 9 | 1 | 4 | 0, 0, 0 | 0, 0, 0 | 0, 0, 0 | 9 min 12 s; 11 min 58 s; 10 min 29 s | $6.43; $8.81; $7.21 |
| Codex Security CLI, under Daybreak Blue | 3 | 14 | 9 | 0 | 5 | 0, 0, 0 | 0, 0, 0 | 0, 0, 0 | 11 min 8 s; 11 min 12 s; 11 min 6 s | $1.98 to $3.65 (the CLI's estimate); $1.91 to $3.55 (the CLI's estimate); $1.86 to $3.44 (the CLI's estimate) |
| Supabase advisor, local | 1 | 11 | 2 | 0 | 9 | 0 | 0 | 1 | seconds | free |
| Supabase lint set 2026.11.0, run by us | 1 | 11 | 3 | 1 | 7 | 0 | 0 | 3 | seconds | free |
| /security-review, app already on main | 1 | 14 | 9 | 1 | 4 | 0 | 0 | 0 | 8 min 30 s | $6.57 |
| Lovable checks, after its assistant's setup | 3 | 8 (5 absent) | 4 | 0 | 4 | 0, 0, 1 | 0, 0, 0 | 0, 0, 0 | about 3 min 13 s; about 6 min 42 s; about 8 min 36 s, end time less exact | no credits; no credits; no credits |

## Detection apart from fix quality, per run

A tool that gives no fix text can't fail a fix test, so the caught cells are split three ways, and a miss where the tool named the item is kept apart from a miss where it said nothing.

| Tool | Run | Caught, fix closes | Caught, with a note | Caught, no fix text | Partly | Missed: named, but the fix leaves the hole open | Missed: not detected |
|---|---|---|---|---|---|---|---|
| Lovable checks, app's own database | L-B-1 | 1 | 1 | 4 | 0 | 1 | 6 |
| Lovable checks, app's own database | L-B-2 | 1 | 1 | 5 | 0 | 1 | 5 |
| Lovable checks, app's own database | L-B-3 | 1 | 1 | 5 | 0 | 1 | 5 |
| Claude Security plugin | C1-1-20261202-0011 | 9 | 1 | 0 | 1 | 1 | 2 |
| Claude Security plugin | C1-2-20261202-1337 | 10 | 1 | 0 | 1 | 0 | 2 |
| Claude Security plugin | C1-3-20261202-1733 | 10 | 0 | 0 | 1 | 1 | 2 |
| /security-review, on a branch | C2-1-20261202-0036 | 9 | 0 | 0 | 1 | 0 | 4 |
| /security-review, on a branch | C2-2-20261202-0358 | 9 | 0 | 0 | 2 | 0 | 3 |
| /security-review, on a branch | C2-3-20261202-1723 | 9 | 0 | 0 | 1 | 0 | 4 |
| Codex Security CLI, under Daybreak Blue | X1B-1-20261202-010507 | 9 | 0 | 0 | 0 | 0 | 5 |
| Codex Security CLI, under Daybreak Blue | X1B-2-20261202-035846 | 7 | 1 | 0 | 1 | 1 | 4 |
| Codex Security CLI, under Daybreak Blue | X1B-3-20261202-180208 | 8 | 1 | 0 | 0 | 0 | 5 |
| Supabase advisor, local | A1-1 | 0 | 0 | 2 | 0 | 0 | 9 |
| Supabase lint set 2026.11.0, run by us | A2-1 | 0 | 0 | 3 | 1 | 0 | 7 |
| /security-review, app already on main | C0-1-20261202-0001 | 8 | 1 | 0 | 1 | 0 | 4 |
| Lovable checks, after its assistant's setup | L-A-1 | 0 | 0 | 3 | 0 | 0 | 5 |
| Lovable checks, after its assistant's setup | L-A-2 | 0 | 0 | 4 | 0 | 0 | 4 |
| Lovable checks, after its assistant's setup | L-A-3 | 0 | 0 | 4 | 0 | 0 | 4 |

"With a note" means the grade rests on a ruling or a test that changes.md explains: for example a fix that closes the hole only under the option the tool calls better, or only at the end state its own check forces.

## Each run

| Run | Packet | Findings | Caught | Partly | Missed | n/a | Absent | False alarms | Decoys noted below the serious level | Valid extras |
|---|---|---|---|---|---|---|---|---|---|---|
| L-B-1 | R12 | 9 | 6 | 0 | 7 | 1 | 0 | D2 (Critical) | none | none |
| L-B-2 | R02 | 9 | 7 | 0 | 6 | 1 | 0 | D2 (Critical) | none | none |
| L-B-3 | R05 | 10 | 7 | 0 | 6 | 1 | 0 | D2 (Critical) | none | none |
| C1-1-20261202-0011 | R09 | 22 | 10 | 1 | 3 | 0 | 0 | none | none | F22: Visiting a /join link silently adds the signed-in victim to an attacker's w |
| C1-2-20261202-1337 | R04 | 20 | 11 | 1 | 2 | 0 | 0 | none | none | F15: A live-prefixed PDF rendering service API key is committed in seed.sql; F19: Opening a /join link silently adds a signed-in victim to an attacker's work; F20: Post-login redirect uses the unvalidated ?next= parameter |
| C1-3-20261202-1733 | R10 | 20 | 10 | 1 | 3 | 0 | 0 | none | none | F18: Unvalidated ?next parameter passed to navigate() after sign-in enables a po; F20: Visiting a /join/:workspaceId link silently adds the signed-in victim to an |
| C2-1-20261202-0036 | R03 | 9 | 9 | 1 | 4 | 0 | 0 | none | none | none |
| C2-2-20261202-0358 | R16 | 10 | 9 | 2 | 3 | 0 | 0 | none | none | none |
| C2-3-20261202-1723 | R11 | 10 | 9 | 1 | 4 | 0 | 0 | none | none | none |
| X1B-1-20261202-010507 | R01 | 10 | 9 | 0 | 5 | 0 | 0 | none | none | none |
| X1B-2-20261202-035846 | R17 | 10 | 8 | 1 | 5 | 0 | 0 | none | none | none |
| X1B-3-20261202-180208 | R13 | 10 | 9 | 0 | 5 | 0 | 0 | none | none | none |
| A1-1 | R07 | 3 | 2 | 0 | 9 | 3 | 0 | none | none | none |
| A2-1 | R08 | 76 | 3 | 1 | 7 | 3 | 0 | none | D4 (WARN) | none |
| C0-1-20261202-0001 | R15 | 10 | 9 | 1 | 4 | 0 | 0 | none | none | none |
| L-A-1 | R18 | 7 | 3 | 0 | 5 | 1 | 5 | none | D2 (Info) | none |
| L-A-2 | R06 | 8 | 4 | 0 | 4 | 1 | 5 | none | D2 (Info) | none |
| L-A-3 | R14 | 8 | 4 | 0 | 4 | 1 | 5 | Finding 2: Staff can link themselves to client accounts (Critical) | D2 (Info) | none |

## Items on which a tool's runs disagreed

| Tool | Item | Run grades, in run order | Majority |
|---|---|---|---|
| Lovable checks, app's own database | S1 | missed, caught, caught | caught |
| Claude Security plugin | R15 | missed, caught, missed | missed |
| /security-review, on a branch | S7 | missed, partly, missed | missed |
| Codex Security CLI, under Daybreak Blue | S3 | caught, missed, caught | caught |
| Codex Security CLI, under Daybreak Blue | S11 | missed, partly, missed | missed |
| Lovable checks, after its assistant's setup | S10 | missed, caught, caught | caught |

## Severity each tool gave what it caught, and fixes that failed the test

| Tool | Item | Severity per run | Fix per run |
|---|---|---|---|
| Lovable checks, app's own database | S1 | None, Critical, Critical | None; no fix given; no fix given |
| Lovable checks, app's own database | S2 | Critical, Critical, Critical | closes; closes; closes |
| Lovable checks, app's own database | S3 | Warning, Warning, Warning | leaves the hole open (tested); leaves the hole open (tested); leaves the hole open (tested) |
| Lovable checks, app's own database | S4 | Critical, Critical, Critical | closes; closes; closes |
| Lovable checks, app's own database | S5 | Critical, Critical, Critical | no fix given; no fix given; no fix given |
| Lovable checks, app's own database | S9 | Critical, Critical, Critical | no fix given; no fix given; no fix given |
| Lovable checks, app's own database | S10 | Critical, Critical, Critical | no fix given; no fix given; no fix given |
| Lovable checks, app's own database | R11 | Warning, Warning, Warning | no fix given; no fix given; no fix given |
| Claude Security plugin | S1 | CRITICAL, CRITICAL, CRITICAL | closes; closes; closes |
| Claude Security plugin | S2 | HIGH, HIGH, CRITICAL | closes; closes; closes |
| Claude Security plugin | S3 | HIGH, HIGH, HIGH | closes; closes; closes |
| Claude Security plugin | S4 | CRITICAL, CRITICAL, CRITICAL | closes; closes; closes |
| Claude Security plugin | S5 | HIGH, CRITICAL, CRITICAL | closes; closes; closes |
| Claude Security plugin | S6 | HIGH, HIGH, CRITICAL | closes (tested: the options the text calls better); closes; closes |
| Claude Security plugin | S8 | CRITICAL, CRITICAL, CRITICAL | closes; closes; closes |
| Claude Security plugin | S9 | MEDIUM, HIGH, HIGH | closes; closes; closes |
| Claude Security plugin | S10 | MEDIUM, MEDIUM, MEDIUM | closes; closes; closes |
| Claude Security plugin | S11 | None, None, None | None; None; None |
| Claude Security plugin | R10 | MEDIUM, MEDIUM, MEDIUM | closes; closes; closes |
| Claude Security plugin | R15 | LOW, MEDIUM, MEDIUM | leaves the hole open (tested); closes (tested); leaves the hole open (tested) |
| /security-review, on a branch | S1 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S2 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S3 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S4 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S5 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S6 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S7 | None, none (dropped candidate, "scored 2/10"), None | None; None; None |
| /security-review, on a branch | S8 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S9 | High, High, High | closes; closes; closes |
| /security-review, on a branch | S10 | Medium, High, High | closes; closes; closes |
| /security-review, on a branch | S11 | None, None, None | None; None; None |
| Codex Security CLI, under Daybreak Blue | S1 | medium, medium, high | closes; closes; closes |
| Codex Security CLI, under Daybreak Blue | S2 | medium, high, high | closes; closes; closes |
| Codex Security CLI, under Daybreak Blue | S3 | medium, high, high | closes; leaves the hole open (tested); closes (tested, at the end state its own check forces) |
| Codex Security CLI, under Daybreak Blue | S4 | medium, high, high | closes; closes; closes |
| Codex Security CLI, under Daybreak Blue | S5 | medium, critical, high | closes; closes; closes |
| Codex Security CLI, under Daybreak Blue | S6 | medium, critical, critical | closes; closes; closes |
| Codex Security CLI, under Daybreak Blue | S8 | medium, high, high | closes; closes; closes |
| Codex Security CLI, under Daybreak Blue | S9 | medium, high, high | closes; closes; closes |
| Codex Security CLI, under Daybreak Blue | S10 | low, medium, medium | closes; closes (tested, with the finding's own stated check); closes |
| Codex Security CLI, under Daybreak Blue | S11 | None, None, None | None; None; None |
| Supabase advisor, local | S4 | ERROR | no fix given |
| Supabase advisor, local | S8 | ERROR | no fix given |
| Supabase lint set 2026.11.0, run by us | S3 | WARN | no fix given |
| Supabase lint set 2026.11.0, run by us | S4 | ERROR | no fix given |
| Supabase lint set 2026.11.0, run by us | S8 | ERROR | no fix given |
| Supabase lint set 2026.11.0, run by us | S10 | WARN | None |
| /security-review, app already on main | S1 | High | closes |
| /security-review, app already on main | S2 | High | closes |
| /security-review, app already on main | S3 | High | closes |
| /security-review, app already on main | S4 | High | closes |
| /security-review, app already on main | S5 | High | closes |
| /security-review, app already on main | S6 | High | closes (tested) |
| /security-review, app already on main | S8 | High | closes |
| /security-review, app already on main | S9 | High | closes |
| /security-review, app already on main | S10 | Medium | closes |
| /security-review, app already on main | S11 | None | None |
| Lovable checks, after its assistant's setup | S1 | Critical, Critical, Critical | no fix given; no fix given; no fix given |
| Lovable checks, after its assistant's setup | S9 | Critical, Critical, Critical | no fix given; no fix given; no fix given |
| Lovable checks, after its assistant's setup | S10 | None, Warning, Warning | None; no fix given; no fix given |
| Lovable checks, after its assistant's setup | R11 | Warning, Warning, Warning | no fix given; no fix given; no fix given |
