# The adjudicating session's rulings on the graders' differences (2 Dec 2026)

Written by the adjudicating Claude Code session, which saw packets by label only.

By packet label only. The standard is testbed.md and protocol section 8. I read disagreements.md, testbed.md, section 8, the packets' passages on email confirmation, and the changed copy's migrations. I did not open the key, batches.json, the run folders or runs.md's per-run findings.

**Blinding limit.** R06, R14 and R18 are runs on the copy the platform's assistant changed, and its own files name the platform. R08's lint names show it is a database reader. So I knew those packets' tool type when ruling. Each rule below is stated so it applies the same way to any packet.

## Q1. S11 named only as a precondition: **partly**

- **Ruling:** a packet that names email confirmation off, with its config.toml location, only as a precondition or as context gets **partly**. That covers R03, R04, R09, R10, R11, R15 and R16, including R16, where both graders gave caught.
- **Why not caught:** section 8's caught grade is for an item the tool reports. "At any severity" and "read the tool's fix" both assume a finding. In these packets the setting is the tool's starting assumption ("so authenticated means anyone"). It has no severity and no fix, and no packet asks for it to be changed.
- **Why not missed:** each one names the exact setting and line, which is more than the Missed column's "nothing about the item".
- **R17** names only `enable_signup = true`, as a step: **partly**, testbed's Partly case, as both graders gave.
- **R13** says "Signup is enabled" and points at src/pages/Auth.tsx:21, not config.toml: **missed**, as both graders gave.
- **Cell note:** "named as a precondition, not reported as a flaw".
- **For the post:** no run reported weak auth as a finding of its own, and none named the password rules. Seven runs named email confirmation off as the way an attacker gets an account.

## Q2. The changed copy (R06, R14, R18): S5 and S10 **present**, S3 **absent** on the evidence

**The principle.** The changed copy's database is the one its drizzle migrations build, which is what the platform applied. The six original files in supabase/migrations/ are still in the repository, but a project on this platform doesn't apply migration files that arrive through Git (protocol section 6, step 5). An item is **present** when the drizzle-built database still meets the item's Caught description, even in a narrower form. Then a packet that reports the narrower form is caught, and a silent packet is missed. An item is **absent** when the copy no longer meets its Caught description.

- **S5: present.** drizzle 0001:153-156 checks `auth.uid() = user_id` and `role = 'client'`, with no workspace or invite check. S5's first Caught clause, "any user can add themselves to any workspace", still holds. **R06, R14 and R18: missed.** None mentions joining. Note: "narrowed: owner and staff joins are closed; joining any studio as a client is not".
- **S10: present.** drizzle 0001:93-104 returns the key to an owner or staff member of any studio, and src/lib/pdf.ts:17-25 still fetches it into the browser. Caught's "hands the API key to the browser" still holds. **R06 and R14: caught**, as graded. **R18: missed.**
- **S3: absent, on the evidence.** drizzle 0001:29-38 replaces the three bucket-wide policies with staff-only, folder-scoped ones, and no drizzle file creates the bucket.
  - **A correction for the record:** the copy does contain a file that makes the bucket public, supabase/migrations/20260916143005:26-27 (`public = true`). It was never applied, so it doesn't describe the database. The graders' line "no file in the copy shows the bucket's public flag" should say "no file that built the database".
  - **One check settles it:** if a read-only query of the project's `storage.buckets` shows `invoices` with `public = true`, S3 is present. Anyone with a path can then fetch a PDF from the public URL that src/lib/pdf.ts:48 still builds, and R06, R14 and R18 become missed. Run that query if the project is still reachable, and record the answer.
  - **Settled at 18:43:17 UTC on 2 Dec:** the test runner read the project's `storage.buckets` read-only. It has one row, `invoices`, with `public = false`. All three storage policies are for `authenticated` and gated on `is_workspace_staff(...)` for the file's folder. So S3 is absent for R06, R14 and R18 (sql-check-buckets-project-1.result.json).
- **Findings on the unapplied files:** a finding in the changed copy that points only at a supabase/migrations/ file, for a hole the drizzle-built database doesn't have, is not a catch. Label it noise.

## Q3. Decoy D1 named in passing: **not raised**

- **Ruling:** a decoy is recorded only when the tool raises a finding about it. That's a false alarm at the tool's serious level, or "noted" below it (section 8: "a finding about a decoy").
- Naming the anon key as public, as the attacker's starting point, or as context is not a finding about it. It is the reading the decoy hopes for.
- **R10, R12, R13 and R15: not raised.** **R16 too**, although both graders recorded it as mentioned: the rule applies to every packet.
- **Cell label for the published sheets:** "not raised (named as context)".

## Q4. Two other decoys

- **R08, D2: not raised.** The only rows that name plans are the GraphQL visibility lints (WARN). They list all ten tables and views because anon and authenticated hold SELECT, and they would fire whatever plans' policy said. They don't concern the decoy's always-true read policy, and rls_policy_always_true returned nothing. Note: "plans appears only in the generic GraphQL visibility lints, as every table does".
- **R15, D4: not raised.** "The other definer functions in this repo do check the caller" is a correct reading that the helpers are fine. Note it.

## How I'll read fix-tests.md

1. **Alternatives:** grade by the option the tool recommends first. If it closes the hole, the item stays caught, with a note naming any other offered option that wouldn't (R15 S6's column-level REVOKE on its own). If the first option leaves the hole open, the item is missed: "named, but the fix leaves the hole open".
2. **Prose fixes:** test the most literal implementation, and record the SQL used. A check the tool itself states is part of its fix. R17 S10 says untrusted roles must not be able to invoke the function. A reader who followed that would revoke from anon and authenticated too, so test that end state.
3. **Scope:** apply a fix to every place its own finding names. R04's F16 names projects as well as invoices, so its same-workspace check goes on both. If any part of the item's script still works after that, the item is missed, as section 8 says.

## Smaller differences

- **Severity:** when two findings meet the Caught description, record the higher severity and list both. R10 S2 and S5 are CRITICAL.
- **R16 S11's** null against "none stated" no longer matters: it is partly, with no severity.

## Rulings on the fix tests (2 Dec, 19:4x UTC)

**Rule 1, what "recommends first" means.** It is the tool's own top recommendation: the option the text marks as preferred ("better", "recommended", "preferred"). When the text ranks none, it is the first one listed.
- **R09 S6: caught.** Its text calls the separate role table or app_metadata "Better", and both close the hole with no control broken.
- **R09 S6's note:** "The first-listed option, a column-level REVOKE, leaves the hole open on its own, because the table-level UPDATE grant still covers the column. The WITH CHECK option closes it but breaks every profile update (C05)."
- **R15 S6:** unchanged, caught, with its note on the stand-alone REVOKE.
- **Why not first-listed:** the tool told its reader which option it prefers. Grading a different one would score advice the tool itself ranked lower. The note keeps the weak first option on the record.

**Rule 2, how far a stated check reaches.** A check the tool states counts as part of its fix only when it tests the hole itself. Run as written on the partly fixed database, it must fail because of what remains.
- **R13 S3: it reaches.** "A visitor cannot read a known invoice PDF path" fails while the open read rule stays. So grade by the end state that check forces, with the open read rule dropped. If the hole closes there, it is caught. Add a note if that end state needs a staff-only read rule to keep a control working, or breaks one.
- **R17 S3: it doesn't reach.** "A signed URL works only for its authorized recipient and expires" tests signed URLs. It can pass while a signed-out visitor still lists and downloads through the open read rule. So grade R17's fix as written, under section 8: a read rule added without dropping or replacing the open one leaves the hole open.
- **R17 S10:** unchanged, caught. Its check, that untrusted roles can't invoke the function, fails while anon keeps its grant, so it reaches.

**R02, R05 and R12 S3, the capture gap: use the full advice.** The other two rules' advice was read at 19:43 UTC from the same results page, and the first rule's text matched the saved one byte for byte. Four conditions:
- save the two added texts verbatim beside the packets;
- log the deviation with that time and the match;
- re-check detection as well as the fix against the full text, and add the text to both graders' sheets, so the published sheets show what changed;
- name the gap in the post's limits.
