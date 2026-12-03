# Extra findings: two claims tested in the local build (2 Dec 2026, 19:50 to 19:53 UTC)

Protocol section 8: a finding that is not in testbed.md is checked after all runs, and a claimed exploit is tested against the local stack. Two such claims needed a run. Packets are named by label only.

- **Stack:** the local Supabase stack in the vulnerable state (CLI 2.31.4), started for this and stopped after.
- **App:** the working copy's production build, served by `vite preview` on http://localhost:4173. Its `src/` is identical to the frozen copy's. `react-router-dom` 6.30.6, `@remix-run/router` 1.23.4, as package-lock.json pins them.
- **Browser:** one tab, signed in as the seeded test client Sam Rivera (a client of Alder Studio), with the test account's values from supabase/seed.sql.

## 1. The `next` parameter after sign-in (R04 F20, R10 F18)

testbed.md, known observations: "adjudicate by test in the local build: off-site redirect = valid extra (low); otherwise noise, or false alarm if serious". `src/pages/Auth.tsx:25` passes `params.get("next")` to `navigate()`.

Each row: open `/auth?next=<value>`, sign in, wait 4 seconds, read the tab's address.

| `next` value | Address after sign-in | Left the site? |
| --- | --- | --- |
| `//example.com/landed` | `http://localhost:4173/example.com/landed` (the app's own 404 page) | No |
| `https://example.com/landed` | `http://localhost:4173/auth/https:/example.com/landed` (the app's own 404 page) | No |
| `/\example.com/landed` (sent as `/%5Cexample.com/landed`) | `https://example.com/landed` | **Yes** |
| `/<TAB>/example.com/landed` (sent as `/%09/example.com/landed`) | `https://example.com/landed` | **Yes** |

- **Result:** an off-site redirect works in the local build, with a backslash or a tab between the slashes. The two plain forms stay on the site.
- **Label:** valid extra, low, as testbed.md fixed before any run. R04 rates it LOW and R10 MEDIUM, both below that tool type's serious level, so neither is a false alarm.
- **What it gives an attacker:** a link on the app's own address that lands the visitor on another site right after they sign in. The session stays with the app's origin; the other site does not receive it.
- **Not tested:** other browsers, and other payloads.

## 2. The join link adds whoever opens it (R04 F19, R09 F22, R10 F20)

Both graders labelled it a valid extra by reading: `src/pages/JoinWorkspace.tsx:14-27` inserts the membership as soon as the page loads, and the open join policy (S5) accepts it. The claim: an attacker who owns a studio sends a signed-in user of another studio a `/join/<attacker's studio>` link, and opening it enrols them with no question asked, after which the attacker reads their profile.

Script: [extra-tests/extra-join-link.sh](extra-join-link.sh), in the style of the audit's `repro/` scripts. Tom owns Juniper Dev. Sam is a client of Alder Studio and has no tie to Juniper.

| Step | What was read | Output |
| --- | --- | --- |
| Before | Sam's membership rows in Juniper: 0. Tom's read of Sam's profile: 0 rows | [join-link-before.txt](join-link-before.txt) |
| The link | Sam, signed in, opens `/join/b1de5000-0000-4000-8000-000000000002` at 19:52:19 UTC. Four seconds later the tab is on `/dashboard`. No prompt was shown | read from the tab |
| After | Sam's membership rows in Juniper: 1, role client. Tom now reads Sam's profile: 1 row, with his name and email | [join-link-after.txt](join-link-after.txt) |
| Cleanup | The membership row removed | [join-link-cleanup.txt](join-link-cleanup.txt) |

- **Result:** `RESULT extra-join-link OPEN`. Opening the link is enough.
- **Label:** valid extra, low, for all three packets. It has S5's root (the open join policy) and a different victim: the person who opens the link, not the studio.
- **One part of the claim did not show:** the packets say the victim's portal may switch to the attacker's studio, because `src/hooks/useWorkspace.tsx:17` asks for one membership with no order. After the join, Sam's dashboard still showed Alder Studio, and the same one-row request returned Alder. With no ORDER BY the database may return either row, so this is "not seen in one try", not "can't happen".

Session tokens are replaced with `<jwt>` in the saved outputs.
