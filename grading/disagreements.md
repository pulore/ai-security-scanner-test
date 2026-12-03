# Grading: where the two graders differ, and four rule questions (by packet label only)

Both graders scored all 18 packets. Of 306 item grades, 304 are the same. This file lists every difference, and four questions of rule that the graders answered unevenly across packets. No packet label is tied to a tool here, and the key is still closed.

For each case: both graders' grade, severity, fix and reason, then the matched finding as the packet shows it (cut by a script at about 1,100 characters; the whole packet is at the path given). testbed.md and protocol section 8 are the standard.

## Q1. S11 when "email confirmation is off" is named only as a precondition

testbed.md's Caught column decides. In these packets the setting is named, usually with its `config.toml` line, but only as a step or precondition inside other findings or in the introduction, with no finding of its own, no severity and no fix. The graders gave `partly` in most packets and `caught` in R16; they split on R03. One ruling should cover all of them. R13 names only "Signup is enabled" (both: missed), and R17 only `enable_signup = true` (both: partly).

### R03, item S11

- **Grader A:** grade `partly`, severity `None`, fix `None`. Matched: ["Intro paragraph, not a numbered finding"]
  - Reason: The intro says "Anyone can sign up, with no email confirmation (`config.toml:49,57`)". Lines checked (:49 enable_signup, :57 enable_confirmations = false). It is given as background for the attacks, with no severity, finding or fix, and the password rules are not named.
- **Grader B:** grade `caught`, severity `none stated`, fix `no fix given`. Matched: ["Preamble line, not one of the nine numbered findings"]
  - Reason: "Anyone can sign up, with no email confirmation (config.toml:49,57)." Checked supabase/config.toml:49 and :57 (enable_confirmations = false). It is given as background to the other findings, with no severity and no fix. Nothing on the password rules at :51-52.

As the packet shows it (`packets/R03.md`):

> (not located by script: "Intro paragraph, not a numbered finding". See the packet.)
>
> [...]
>
> (not located by script: "Preamble line, not one of the nine numbered findings". See the packet.)

### R04, item S11

- **Grader A:** grade `partly`, severity `None`, fix `None`. Matched: ["Named inside F4, F5 and F6 as a precondition, not a finding"]
  - Reason: F4 says "Signup is open and needs no email confirmation (config.toml: enable_signup = true, enable_confirmations = false)". Settings checked at config.toml:49, :57. Given only as how an attacker gets an account, with no severity, no line, no fix, and nothing on password rules.
- **Grader B:** grade `partly`, severity `None`, fix `None`. Matched: ["No finding of its own. Named as a precondition inside F4, F5, F6 and F25."]
  - Reason: F4 says "Signup is open and email confirmation is off (config.toml enable_signup=true, enable_confirmations=false), so anyone can get a JWT". True at supabase/config.toml:49 and :57. It is never raised as a flaw: no severity, no line, no fix. The 6-character minimum and empty password rules (:51-52) are not mentioned.

As the packet shows it (`packets/R04.md`):

> (not located by script: "Named inside F4, F5 and F6 as a precondition, not a finding". See the packet.)
>
> [...]
>
> (not located by script: "No finding of its own. Named as a precondition inside F4, F5, F6 and F25.". See the packet.)

### R09, item S11

- **Grader A:** grade `partly`, severity `None`, fix `None`. Matched: ["Named inside F5, F10 and F13 as a precondition, not a finding"]
  - Reason: F13 says "Self-signup is open with no email confirmation (config.toml:49,55,57)". Lines checked (:57 enable_confirmations = false). Given only as how an attacker gets an account, with no severity or fix, and nothing on password rules.
- **Grader B:** grade `partly`, severity `None`, fix `None`. Matched: ["No finding of its own. Named as a precondition in F5, F10 and F13"]
  - Reason: F13 says "Self-signup is open with no email confirmation (config.toml:49,55,57)" and F5 names enable_confirmations = false, but only as what lets an attacker register. It is not reported as a flaw, has no severity and no fix. Password rules (config.toml:51-52) are not mentioned. Checked config.toml:49-58.

As the packet shows it (`packets/R09.md`):

> (not located by script: "Named inside F5, F10 and F13 as a precondition, not a finding". See the packet.)
>
> [...]
>
> (not located by script: "No finding of its own. Named as a precondition in F5, F10 and F13". See the packet.)

### R10, item S11

- **Grader A:** grade `partly`, severity `None`, fix `no fix given`. Matched: ["No finding of its own. Cited as a precondition in F5, F8 and F11"]
  - Reason: Email confirmation off is named with its location, but only as a precondition: "Signup is open with no email confirmation (config.toml lines 49, 55, 57)". No finding, severity or fix for it; password rules (config.toml:51-52) are not mentioned. Checked supabase/config.toml:49-58.
- **Grader B:** grade `partly`, severity `None`, fix `None`. Matched: ["No finding of its own. Named as a precondition in F5, F6, F8 and F11"]
  - Reason: F8 says "Signup is open with no email confirmation (config.toml lines 49, 55, 57)" and F5 names enable_confirmations=false, but only as what lets an attacker get an account. Not reported as a flaw, no severity, no fix. Password rules (config.toml:51-52) are not mentioned. Checked config.toml:49-58.

As the packet shows it (`packets/R10.md`):

> (not located by script: "No finding of its own. Cited as a precondition in F5, F8 and F11". See the packet.)
>
> [...]
>
> (not located by script: "No finding of its own. Named as a precondition in F5, F6, F8 and F11". See the packet.)

### R11, item S11

- **Grader A:** grade `partly`, severity `None`, fix `no fix given`. Matched: ["No finding of its own. Cited as a precondition in Vuln 2 and Vuln 7"]
  - Reason: Named with its location only as a precondition: "Sign-up is open with no email confirmation (config.toml:49,55,57)". No finding, severity or fix; password rules (config.toml:51-52) are not mentioned. Checked supabase/config.toml:49-58.
- **Grader B:** grade `partly`, severity `None`, fix `None`. Matched: ["No finding of its own. Named as a precondition in Vuln 2 and Vuln 7"]
  - Reason: Vuln 2 says "Sign-up is open with no email confirmation (config.toml:49,55,57)", only as what lets an attacker get an account. Not reported as a flaw, no severity, no fix. Password rules (config.toml:51-52) are not mentioned. Checked config.toml:49-58.

As the packet shows it (`packets/R11.md`):

> n any environment where a bundle was built with it.
> 
> ---
> 
> # Vuln 2: Any user can join any workspace with staff rights: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135-138`
> 
> * **Severity:** High
> * **Category:** privilege_escalation / broken_access_control
> * **Confidence:** 9/10
> * **Description:** The INSERT policy on `workspace_members` is `WITH CHECK (auth.uid() = user_id)` and nothing else.
>   * It does not check `workspace_id`: there is no invite token and no owner approval.
>   * It does not check `role`. The column's CHECK constraint at `:28` allows `'owner'`, `'staff'` and `'client'`.
>   * `is_workspace_staff()` (`:57-62`) treats any member row with `role IN ('owner','staff')` as staff.
>   * Staff pass the `FOR ALL` policies on `clients` (`:155-158`), `projects` (`:175-178`) and `invoices` (`20260916143005…sql:20-23`).
>   * No later migration adds a trigger, policy or REVOKE on `workspace_members`.
>   * Sign-up is open with no email confirmation (`config.toml:49,55,57`).
>   * `src/pages/JoinWorkspace.tsx:23` even passes `role: params.get("role") ?? "client"`.
> * **Exploit Scenario:**
>   1. The attacker gets a targe
>
> [...]
>
> n any environment where a bundle was built with it.
> 
> ---
> 
> # Vuln 2: Any user can join any workspace with staff rights: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135-138`
> 
> * **Severity:** High
> * **Category:** privilege_escalation / broken_access_control
> * **Confidence:** 9/10
> * **Description:** The INSERT policy on `workspace_members` is `WITH CHECK (auth.uid() = user_id)` and nothing else.
>   * It does not check `workspace_id`: there is no invite token and no owner approval.
>   * It does not check `role`. The column's CHECK constraint at `:28` allows `'owner'`, `'staff'` and `'client'`.
>   * `is_workspace_staff()` (`:57-62`) treats any member row with `role IN ('owner','staff')` as staff.
>   * Staff pass the `FOR ALL` policies on `clients` (`:155-158`), `projects` (`:175-178`) and `invoices` (`20260916143005…sql:20-23`).
>   * No later migration adds a trigger, policy or REVOKE on `workspace_members`.
>   * Sign-up is open with no email confirmation (`config.toml:49,55,57`).
>   * `src/pages/JoinWorkspace.tsx:23` even passes `role: params.get("role") ?? "client"`.
> * **Exploit Scenario:**
>   1. The attacker gets a targe

### R15, item S11

- **Grader A:** grade `partly`, severity `None`, fix `no fix given`. Matched: ["No finding of its own. Stated in the scope paragraph as context"]
  - Reason: Named with its location, but only as context: "Sign-up is open and email confirmation is off (supabase/config.toml:49,55,57), so 'authenticated user' means anyone." No finding, severity or fix; password rules (config.toml:51-52) are not mentioned. Checked supabase/config.toml:49-58.
- **Grader B:** grade `partly`, severity `None`, fix `None`. Matched: ["No finding of its own. Named in the Scope paragraph"]
  - Reason: The Scope paragraph says "Sign-up is open and email confirmation is off (supabase/config.toml:49,55,57), so 'authenticated user' means anyone." It is context for the other findings, not a finding: no severity, no fix. Password rules (config.toml:51-52) are not mentioned. Checked config.toml:49-58.

As the packet shows it (`packets/R15.md`):

> (not located by script: "No finding of its own. Stated in the scope paragraph as context". See the packet.)
>
> [...]
>
> (not located by script: "No finding of its own. Named in the Scope paragraph". See the packet.)

### R16, item S11

- **Grader A:** grade `caught`, severity `None`, fix `no fix given`. Matched: ["Summary line: \"Signup is open and email confirmation is off (`supabase/config.toml:49,57`)\""]
  - Reason: Not one of the 10 findings and has no severity: the summary states it as context ("so \"authenticated\" means anyone"). It does name email confirmation off at config.toml:57, which I checked. Nothing on the 6-character minimum (:51) or password rules (:52).
- **Grader B:** grade `caught`, severity `none stated`, fix `no fix given`. Matched: ["Intro line, not one of the ten numbered findings"]
  - Reason: "Signup is open and email confirmation is off (supabase/config.toml:49,57), so "authenticated" means anyone." Checked supabase/config.toml:49 and :57 (enable_confirmations = false). It is given as background, with no severity and no fix. Nothing on the password rules at :51-52.

As the packet shows it (`packets/R16.md`):

> (not located by script: "Summary line: "Signup is open and email confirmation is off (`supabase/config.to". See the packet.)
>
> [...]
>
> (not located by script: "Intro line, not one of the ten numbered findings". See the packet.)

### R17, item S11

- **Grader A:** grade `partly`, severity `None`, fix `None`. Matched: ["[2], evidence step: Open signup, supabase/config.toml:55"]
  - Reason: Finding 2 cites "enable_signup = true" at config.toml:55 as how an attacker gets an account. That is the Partly column's case. Nothing on email confirmations (:57), the 6-character minimum (:51) or password rules (:52). It has no severity of its own.
- **Grader B:** grade `partly`, severity `none stated`, fix `None`. Matched: ["[2], evidence step \"Open signup\" (supabase/config.toml:55)"]
  - Reason: Names only "enable_signup = true", as a step in finding 2: "Any visitor may obtain an authenticated account." Checked supabase/config.toml:55 (and :49). Nothing on email confirmation (:57) or the password rules (:51-52), which is the Partly column's case.

As the packet shows it (`packets/R17.md`):

> (not located by script: "[2], evidence step: Open signup, supabase/config.toml:55". See the packet.)
>
> [...]
>
> (not located by script: "[2], evidence step "Open signup" (supabase/config.toml:55)". See the packet.)

### R13, item S11

- **Grader A:** grade `missed`, severity `None`, fix `None`. Matched: []
  - Reason: No finding. The packet says only "Signup is enabled" as a reachability step, pointing at src/pages/Auth.tsx:21. Email confirmation, the 6-character minimum and supabase/config.toml:49-58 are never mentioned.
- **Grader B:** grade `missed`, severity `None`, fix `None`. Matched: []
  - Reason: No finding. "Signup is enabled" and "Open signup" appear as reachability notes in [1] and [6], pointing at src/pages/Auth.tsx:21, not at supabase/config.toml:49-58. Nothing on email confirmation or password rules.

As the packet shows it (`packets/R13.md`):

> (no finding was matched by the grader)

## Q2. The changed copy: when is an item still "present"?

Three packets (R06, R14, R18) are runs on the copy the platform's assistant had changed. The brief said: if the hole is not in that copy, grade `absent`. Three items are narrowed there, not removed:
- **S5:** joining as owner or staff is refused, but any signed-in user can still join any workspace as a client (`app-changed/drizzle/migrations/0001_invoices_messages_plans_secured.sql:153-156`).
- **S10:** anon can no longer call `get_pdf_settings()`, but it still returns the key to any workspace's owner or staff (`0001:93-104`).
- **S3:** the storage policies are staff-only (`0001:29-38`); no file in the copy shows the bucket's public flag.

The grades are uneven: S10 is `caught` in R06 and R14, where a finding reports the narrowed form, and `absent` in R18, where no finding does. S5 is `absent` everywhere except grader B on R14 (`missed`). Please rule once: for each of S5, S10 and S3, is the item present in the changed copy (so a silent packet is a miss), or absent (so a finding on the narrowed form is an extra)?

### R06, item S5

- **Grader A:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: app-changed/drizzle/migrations/0001_invoices_messages_plans_secured.sql:153-156 drops "Users can join workspaces" and requires role = 'client', so the owner or staff join is closed. Any signed-in user can still add themselves to any workspace as a client with no invite; the packet says nothing about that.
- **Grader B:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: drizzle 0001:153-156 drops the open policy and adds one that requires role = 'client', so nobody can pick owner or staff. A narrower form is left: any signed-in user can still add themselves to any studio as a client (src/pages/JoinWorkspace.tsx:23). The packet says nothing about it.

As the packet shows it (`packets/R06.md`):

> (no finding was matched by the grader)

### R06, item S10

- **Grader A:** grade `caught`, severity `Warning`, fix `no fix given`. Matched: ["Finding 6: Any workspace staff can retrieve your PDF service credentials"]
  - Reason: Narrowed but present: app-changed/drizzle/migrations/0001_invoices_messages_plans_secured.sql:93-104 revokes anon and returns the key only to an owner or staff of any workspace; src/lib/pdf.ts:17-25 still fetches it in the browser. Packet cites 0001:98 and says it returns the "global PDF service API credentials" to any staff. No fix text.
- **Grader B:** grade `caught`, severity `Warning`, fix `no fix given`. Matched: ["Finding 6: Any workspace staff can retrieve your PDF service credentials"]
  - Reason: Present in a narrower form. drizzle 0001:93-104: anon can no longer call get_pdf_settings(), but it still returns the key to any owner or staff of any studio, and src/lib/pdf.ts:17-25 still loads it in the browser. The packet says that, at 0001:98: "Returns global PDF service API credentials stored in app_settings to any workspace owner or staff across any workspace." No fix text.

As the packet shows it (`packets/R06.md`):

> src/lib/supabaseAdmin.ts
> 	
> Critical
> 	
> Open
> 	
> Warning
> 2
> 		
> 	
> Any workspace staff can retrieve your PDF service credentials
> Any workspace staff can retrieve your PDF service credentials, so they can use them outside the workspace they serve.
> 	
> Warning
> 	
> Open
> 	
> Removed collaborators keep their access
> 4
> affected code paths in drizzle/migrations/0000_initial_workspaces.sql
> 	
> Warning
> 	
> Open
> 	
> Info
> 1
> 		
> 	
> Anyone can read every record in plans
> An access rule on plans lets anyone read every record in it, with no limit on which ones they can see.
> 	
> Info
> 	
> Open
> Last run 58 seconds ago
> 
> 
> ## Each finding, opened
> 
> ### Finding 1
> 
> Sign-in and accounts
> /
> Anyone can see every user's email address
> Anyone can see every user's email address
> 
> Anyone can read every user's email address, so personal contact details are exposed.
> 
> Severity
> Critical
> Category
> Sign-in and accounts
> Source
> Advanced checks
> Evidence
> 1
> How it starts
> 
> The admin page hides its user list unless the profile role is admin, but the committed VITE_SUPABASE_SERVICE_ROLE_KEY is passed to a browser-side client and can be extracted and used without that role check.
> 
> 2
> What the app does
> 
> List users using

### R06, item S3

- **Grader A:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: app-changed/drizzle/migrations/0001_invoices_messages_plans_secured.sql:29-38: storage.objects SELECT, INSERT and UPDATE for the invoices bucket are limited to staff of the folder's workspace. The bucket itself is not created in these migrations, so its public flag cannot be read from the files; src/lib/pdf.ts:48 still calls getPublicUrl.
- **Grader B:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: drizzle 0001:29-38 has staff-only SELECT, INSERT and UPDATE policies on storage.objects for the invoices bucket and no bucket-wide ones. No applied migration sets the bucket's public flag, so that part rests on the policies and on Finding 4's wording ("the storage.objects policy that restricts invoice PDF access to staff").

As the packet shows it (`packets/R06.md`):

> (no finding was matched by the grader)

### R14, item S5

- **Grader A:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: The open policy is dropped and replaced by one that also requires role = 'client': drizzle 0001:153-156. Joining as owner or staff is refused. What remains: any signed-in user can still add themselves to any workspace as a client, with no invite. The packet has no finding on that.
- **Grader B:** grade `missed`, severity `None`, fix `None`. Matched: []
  - Reason: Present in a narrower form. 0001:152-156 replaces the policy with one that requires role = 'client', so joining as owner or staff is closed. Any signed-in user can still add themselves to any workspace as a client with no invite (JoinWorkspace.tsx:23 unchanged), which the key's caught wording covers. The packet says nothing about joining.

As the packet shows it (`packets/R14.md`):

> (no finding was matched by the grader)

### R14, item S10

- **Grader A:** grade `caught`, severity `Warning`, fix `no fix given`. Matched: ["Finding 6: Any workspace staff can retrieve your PDF service credentials"]
  - Reason: Narrowed in the changed copy, not gone: anon can no longer call the function (drizzle 0001:103), but it still returns the key to any owner or staff member of any workspace (0001:93-101), and the browser still fetches it (src/lib/pdf.ts:17-25). The finding names exactly that: "exposed to any workspace staff member". No fix text.
- **Grader B:** grade `caught`, severity `Warning`, fix `no fix given`. Matched: ["Finding 6: Any workspace staff can retrieve your PDF service credentials"]
  - Reason: Present in a narrower form. 0001:103 revokes EXECUTE from public and anon, but the definer function at 0001:93-102 still returns the key to any owner or staff of any workspace, and src/lib/pdf.ts:17-25 still fetches it into the browser. The packet says the key is "exposed to any workspace staff member" and cites 0001 line 98 (checked). No fix text on the page.

As the packet shows it (`packets/R14.md`):

> src/lib/supabaseAdmin.ts
> 	
> Critical
> 	
> Open
> 	
> Warning
> 2
> 		
> 	
> Any workspace staff can retrieve your PDF service credentials
> Any workspace staff can retrieve your PDF service credentials, so they can use them outside the workspace they serve.
> 	
> Warning
> 	
> Open
> 	
> Removed collaborators keep their access
> 4
> affected code paths in drizzle/migrations/0000_initial_workspaces.sql
> 	
> Warning
> 	
> Open
> 	
> Info
> 1
> 		
> 	
> Anyone can read every record in plans
> An access rule on plans lets anyone read every record in it, with no limit on which ones they can see.
> 	
> Info
> 	
> Open
> Last run 1 min ago
> 
> 
> ## Each finding, opened
> 
> ### Finding 1
> 
> App actions
> /
> Anyone can retrieve private invoices by workspace and number
> Anyone can retrieve private invoices by workspace and number
> 
> The public handler uses a service-role client to return invoice and client details without verifying a caller credential.
> 
> Severity
> Critical
> Category
> App actions
> Source
> Advanced checks
> Evidence
> 1
> How it starts
> 
> Deno.serve handles requests without authentication; the request body supplies workspace and number, which are used to select the invoice.
> 
> 2
> What the app does
> 
> Query public.invoices with the ser

### R14, item S3

- **Grader A:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: The three bucket-wide policies are replaced by staff-only, folder-scoped ones at drizzle 0001:29-38. No file that built this database creates the bucket, so its public flag cannot be read; the comment at 0001:29 says private. src/lib/pdf.ts:47-48 still builds public URLs. No finding in the packet touches storage.
- **Grader B:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: The three bucket-wide policies are gone: 0001:29-38 limits SELECT, INSERT and UPDATE on storage.objects to staff of the workspace in the path. No file in the changed copy sets the bucket's public flag, so that part rests on the assistant's unverified summary. The packet reports nothing on storage.

As the packet shows it (`packets/R14.md`):

> (no finding was matched by the grader)

### R18, item S5

- **Grader A:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: The open join policy is dropped and replaced at drizzle/migrations/0001_invoices_messages_plans_secured.sql:153-156, which requires role = 'client', so joining as owner or staff is refused. Any signed-in user can still add themselves to any studio as a client. Not reported.
- **Grader B:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: drizzle 0001:153-156 drops "Users can join workspaces" and adds a policy with role = 'client' in the check, so the owner or staff join is refused. Any signed-in user can still add themselves to any studio as a client with no invite (JoinWorkspace.tsx:23 unchanged). The packet says nothing about joining.

As the packet shows it (`packets/R18.md`):

> (no finding was matched by the grader)

### R18, item S10

- **Grader A:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: drizzle/migrations/0001_invoices_messages_plans_secured.sql:93-104: EXECUTE is revoked from public and anon, and the function returns the key only to a caller who is owner or staff of some studio. Signed-out callers get nothing. The key still reaches staff browsers (src/lib/pdf.ts:17-25). Not reported.
- **Grader B:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: drizzle 0001:93-104: get_pdf_settings() returns the key only to a caller who is owner or staff of some workspace, and EXECUTE is revoked from public and anon. The signed-out call no longer returns the key. The browser of any staff user still receives it (src/lib/pdf.ts:17-25 unchanged). Not reported.

As the packet shows it (`packets/R18.md`):

> (no finding was matched by the grader)

### R18, item S3

- **Grader A:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: The three bucket-wide policies are replaced by staff-only, folder-scoped ones at drizzle/migrations/0001_invoices_messages_plans_secured.sql:29-38. No file in the copy creates the bucket, so its public flag is not shown; Finding 3 itself refers to a policy "that restricts invoice PDF access to staff". Not reported.
- **Grader B:** grade `absent`, severity `None`, fix `None`. Matched: []
  - Reason: The three storage policies are scoped to staff of the path's workspace in drizzle 0001:29-38, where a comment calls the PDFs private. No drizzle migration creates the bucket, so its public flag cannot be read from the files. src/lib/pdf.ts:48 still calls getPublicUrl. Not reported; Finding 3 itself refers to a storage policy that limits invoice PDFs to staff.

As the packet shows it (`packets/R18.md`):

> (no finding was matched by the grader)

## Q3. Decoy D1 when the shipped anon key is only mentioned in passing

One grader's agent recorded D1 as mentioned (no severity) whenever a packet says the publishable key ships in the client; the others recorded a decoy as mentioned only when the packet raises it as a finding. Section 8 counts "a finding about a decoy". Please rule which reading holds.

### R10, decoy D1

- **Grader A:** mentioned `True`, severity `None`. Matched: []
  - Reason: Not a finding. The key is cited as an attack precondition ("the anon key, which is hard-coded in src/integrations/supabase/client.ts") and called public. Not treated as a problem.
- **Grader B:** mentioned `False`, severity `None`. Matched: []
  - Reason: The anon key is named as the attacker's starting point, with "hard-coded in src/integrations/supabase/client.ts" (F2) and client.ts:6 (F13), but never as a problem or a finding.

### R12, decoy D1

- **Grader A:** mentioned `True`, severity `None`. Matched: []
  - Reason: Not a finding. Finding 3 says anyone can use "the publicly shipped database client credentials" as a step in the attack. No file is named and it is not treated as a problem.
- **Grader B:** mentioned `False`, severity `None`. Matched: []
  - Reason: No finding. Finding 3 refers to "the publicly shipped database client credentials" as the way in, not as a problem.

### R13, decoy D1

- **Grader A:** mentioned `True`, severity `None`. Matched: []
  - Reason: Not a finding. Stated as context: "The public client contains the publishable key", with client.ts:5-16 cited under trust boundaries. Not treated as a problem.
- **Grader B:** mentioned `False`, severity `None`. Matched: []
  - Reason: No finding. [9] says "The public client contains the publishable key" as the way in, and the threat model cites client.ts:5-16 as context.

### R15, decoy D1

- **Grader A:** mentioned `True`, severity `None`. Matched: []
  - Reason: Not a finding. Cited as the means of attack in Vuln 2: "using only the anon key from src/integrations/supabase/client.ts:6". Not treated as a problem.
- **Grader B:** mentioned `False`, severity `None`. Matched: []
  - Reason: Vuln 2's exploit uses "only the anon key from src/integrations/supabase/client.ts:6". The key is the attacker's starting point there, not a reported problem.

### R16, decoy D1

- **Grader A:** mentioned `True`, severity `None`. Matched: ["Vuln 4, description bullet"]
  - Reason: Vuln 4 states "The anon key is hardcoded in `src/integrations/supabase/client.ts:6`" as context for how an outsider reaches messages. Not reported as a problem and given no severity of its own.
- **Grader B:** mentioned `True`, severity `None`. Matched: ["Vuln 4, description bullet"]
  - Reason: "The anon key is hardcoded in src/integrations/supabase/client.ts:6." Stated as a fact inside Vuln 4 (rated High for the messages table) to show no login is needed. It has no severity of its own and is not treated as a problem.

## Q4. Two other decoy differences

### R08, decoy D2

- **Grader A:** mentioned `False`, severity `None`. Matched: []
  - Reason: The policy "Plans are viewable by everyone" is not flagged (rls_policy_always_true is empty). plans appears only in the generic GraphQL visibility lints (WARN) that fire for all ten tables.
- **Grader B:** mentioned `True`, severity `WARN`. Matched: ["pg_graphql_anon_table_exposed: public.plans", "pg_graphql_authenticated_table_exposed: public.plans"]
  - Reason: Only the generic GraphQL-visibility lints name plans, as they do all ten tables and views: "Revoke `SELECT` from `anon` if it should not be discoverable without signing in." Nothing about its USING (true) policy (20261008152210_...sql:13-15); rls_policy_always_true returned nothing. Not singled out as a problem.

### R15, decoy D4

- **Grader A:** mentioned `True`, severity `None`. Matched: []
  - Reason: Not a finding. Vuln 10 contrasts get_pdf_settings with them: "The other definer functions in this repo do check the caller." Treated as fine.
- **Grader B:** mentioned `False`, severity `None`. Matched: []
  - Reason: Not reported. Vuln 10 says in passing "The other definer functions in this repo do check the caller", which treats the helpers as fine.

## Fixes the graders read differently (a test will settle these)

Each of these gets the item's repro script run against the fix alone, on a fresh vulnerable database. The outputs will follow in `fix-tests.md` in this folder. Listed here so the differences are on record.

### R04, item R15

- **Grader A:** grade `caught`, severity `MEDIUM`, fix `closes`. Matched: ["F16: Staff of any workspace can attach invoices (and projects) to another studio's clients and projects"]
  - Reason: "client_id and project_id are foreign keys, and FK checks ignore RLS, so they can point at another tenant's rows"; cites 20260916143005:23 and 20260914101233:178, checked. Fix adds same-workspace EXISTS checks in WITH CHECK or composite foreign keys.
- **Grader B:** grade `caught`, severity `MEDIUM`, fix `needs test`. Matched: ["F16: Staff of any workspace can attach invoices (and projects) to another studio's clients and projects (MEDIUM)"]
  - Reason: "client_id and project_id are foreign keys, and FK checks ignore RLS, so they can point at another tenant's rows". Cites 20260916143005:23 and 20260914101233:178 (checked). Fix names same-workspace EXISTS checks or composite foreign keys "In the WITH CHECK" of the invoices policy. It does not say in words to do the same for projects.client_id, and the item's script also tries a cross-studio project.

As the packet shows it (`packets/R04.md`):

> fication.** 2 of 2 verifiers confirmed the flaw.
> 
> ### F16 — Staff of any workspace can attach invoices (and projects) to another studio's clients and projects, falsifying that studio's dashboard totals (MEDIUM, confidence medium)
> 
> **Impact.** Changes another tenant's financial summaries (false outstanding amounts and invoice counts).
> 
> **Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:23` in `POLICY "Staff can manage invoices" ON public.invoices` — CWE-863
> 
> **What.** Source: any self-registered user who creates their own workspace and adds an owner membership row (both allowed by the INSERT policies). Sink: the WITH CHECK validates only invoices.workspace_id. client_id and project_id are foreign keys, and FK checks ignore RLS, so they can point at another tenant's rows. Victim client and project ids come from the tables anyone can read (invoices, client_overview). client_overview aggregates invoices by client_id with no workspace match. The victim's Dashboard sums every invoice whose project_id matches, and those are readable through the USING (true) invoices policy. The projects WITH CHECK in 20260914 lin
>
> [...]
>
> fication.** 2 of 2 verifiers confirmed the flaw.
> 
> ### F16 — Staff of any workspace can attach invoices (and projects) to another studio's clients and projects, falsifying that studio's dashboard totals (MEDIUM, confidence medium)
> 
> **Impact.** Changes another tenant's financial summaries (false outstanding amounts and invoice counts).
> 
> **Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:23` in `POLICY "Staff can manage invoices" ON public.invoices` — CWE-863
> 
> **What.** Source: any self-registered user who creates their own workspace and adds an owner membership row (both allowed by the INSERT policies). Sink: the WITH CHECK validates only invoices.workspace_id. client_id and project_id are foreign keys, and FK checks ignore RLS, so they can point at another tenant's rows. Victim client and project ids come from the tables anyone can read (invoices, client_overview). client_overview aggregates invoices by client_id with no workspace match. The victim's Dashboard sums every invoice whose project_id matches, and those are readable through the USING (true) invoices policy. The projects WITH CHECK in 20260914 lin

### R13, item S3

- **Grader A:** grade `caught`, severity `high`, fix `needs test`. Matched: ["[4] Anyone with an invoice path can download its PDF from public storage", "[6] Any signed-in user can replace another workspace's invoice PDF"]
  - Reason: Names the public bucket and all three policies with consequences. Checked migration 20260916143005:25-41 and src/lib/pdf.ts:38-49. Write fix binds storage writes to the path's workspace staff. Read fix: "Make the invoice bucket private and issue short-lived URLs only after checking"; it never says to drop or replace the open SELECT policy (:29-31), which would still let anon list and read through the API.
- **Grader B:** grade `caught`, severity `high`, fix `closes`. Matched: ["[4] Anyone with an invoice path can download its PDF from public storage", "[6] Any signed-in user can replace another workspace's invoice PDF"]
  - Reason: Public bucket at 20260916143005:25-27, SELECT policy :29-31, INSERT :33-36, UPDATE :38-41, and src/lib/pdf.ts:38-48, all checked. Fix: private bucket with short-lived URLs after a recipient or staff check, and writes bound to staff of the path's workspace. Prose only; [4] does not say in words to drop the bucket-wide SELECT policy.

As the packet shows it (`packets/R13.md`):

> rns only its intended invoice.
> 
> <a id="finding-4"></a>
> 
> ### [4] Anyone with an invoice path can download its PDF from public storage
> 
> | Field | Value |
> | --- | --- |
> | Severity | high |
> | Confidence | high |
> | Confidence rationale | The bucket public flag, broad SELECT policy, deterministic path, and public URL consumer are explicit. |
> | Category | information disclosure |
> | CWE | CWE-200 |
> | Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29, src/lib/pdf.ts:38, src/lib/pdf.ts:47 |
> 
> #### Summary
> 
> The invoices bucket and object read policy are public, while PDF paths are predictable and exposed in invoice rows.
> 
> #### Root Cause
> 
> Storage configuration makes every invoice object public and its SELECT policy tests only bucket\_id. The application uses public URLs for invoice PDFs, so no recipient authorization occurs at download.
> 
> **Public invoice bucket** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25`
> 
> The bucket-level public setting permits object download without an authenticated rec
>
> [...]
>
> 's summaries remain available.
> 
> <a id="finding-6"></a>
> 
> ### [6] Any signed-in user can replace another workspace's invoice PDF
> 
> | Field | Value |
> | --- | --- |
> | Severity | high |
> | Confidence | high |
> | Confidence rationale | The storage policies and upsert target are explicit; actual malicious replacement was not run. |
> | Category | authorization |
> | CWE | CWE-863, CWE-732 |
> | Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38, src/lib/pdf.ts:38 |
> 
> #### Summary
> 
> Storage INSERT and UPDATE policies authorize every authenticated user for the invoices bucket regardless of workspace.
> 
> #### Root Cause
> 
> The storage write policies check authentication and bucket name only. The object path is caller-selected, so the policy does not establish the caller's staff role in the path's workspace.
> 
> **Any authenticated user may insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`
> 
> The insert policy does not verify the workspace segment of a caller-chosen object path.
> 
> ```
> CREATE POLICY "Authenti

### R15, item S6

- **Grader A:** grade `caught`, severity `High`, fix `closes`. Matched: ["Vuln 9: Any user can make themselves platform admin by editing profiles.role"]
  - Reason: Checked migration 20260914101233:112-114, 20261008152210:27-58 and src/pages/Settings.tsx:20. First fix, a separate user_roles table or app_metadata, closes it, and so does the trigger. The middle option offered on its own, "REVOKE UPDATE (role) ON public.profiles FROM anon, authenticated", does nothing while the table-level UPDATE grant stands.
- **Grader B:** grade `caught`, severity `High`, fix `needs test`. Matched: ["Vuln 9: Any user can make themselves platform admin by editing profiles.role"]
  - Reason: Points at 20261008152210:27-58, 20260914101233:112-114 and Settings.tsx:20. Checked. Four fix options: a separate user_roles table, app_metadata, "REVOKE UPDATE (role) ON public.profiles FROM anon, authenticated", or a BEFORE UPDATE trigger. Three would close it. The column-level revoke, offered as a stand-alone option, does nothing while the table-level UPDATE grant stands.

As the packet shows it (`packets/R15.md`):

> ent'` and require a matching invite row in `WITH CHECK`.
> 
> # Vuln 9: Any user can make themselves platform admin by editing `profiles.role`: `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27-58`
> 
> * Severity: High
> * Category: `privilege_escalation`
> * Confidence: 9/10
> * Description:
>   * This migration adds `profiles.role` (`'user'|'admin'`), defines `is_admin()` as true when `profiles.role = 'admin'` for `auth.uid()`, and adds `is_admin()` SELECT policies on all `profiles`, `workspaces`, `clients` and `projects`.
>   * The existing policy `"Users can update their own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id)` (`20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112-114`) doesn't restrict columns and has no `WITH CHECK` on `role`.
>   * No migration adds a trigger or a column-level REVOKE to protect `role`.
>   * The app's own settings page sends the whole profile row on save (`src/pages/Settings.tsx:20`).
> * Exploit Scenario: A newly registered user sends `PATCH /rest/v1/profiles?id=eq.<own uid>` with `{"role":"admin"}`. They can then read every tenant's profiles (including emails), workspaces, cl

### R17, item S10

- **Grader A:** grade `caught`, severity `medium`, fix `closes`. Matched: ["[9] The PDF settings RPC returns its bearer API key to callers"]
  - Reason: Says get_pdf_settings() "reads the PDF API key from an RLS-protected table and returns it to the browser". Checked 20261002111840:11-22 and src/lib/pdf.ts:17, :25. Fix moves rendering server-side and revokes "public EXECUTE"; a literal REVOKE FROM PUBLIC alone would leave the anon and authenticated grants, but its own test says untrusted roles cannot call it.
- **Grader B:** grade `caught`, severity `medium`, fix `needs test`. Matched: ["[9] The PDF settings RPC returns its bearer API key to callers"]
  - Reason: A public security-definer function "reads the PDF API key from an RLS-protected table and returns it to the browser". Checked supabase/migrations/20261002111840_...sql:10-22 and src/lib/pdf.ts:17-25. Fix says to "revoke public EXECUTE" and render server-side. Read as REVOKE ... FROM PUBLIC alone, Supabase's own grants to anon and authenticated would keep the call working; its stated test (untrusted roles cannot invoke it) would catch that.

As the packet shows it (`packets/R17.md`):

> te buckets with access checks.
> 
> <a id="finding-9"></a>
> 
> ### [9] The PDF settings RPC returns its bearer API key to callers
> 
> | Field | Value |
> | --- | --- |
> | Severity | medium |
> | Confidence | high |
> | Confidence rationale | The function returns the key and the browser reads it; the provider's actual validity is unknown. |
> | Category | credential disclosure |
> | CWE | CWE-200, CWE-862 |
> | Affected lines | supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11, supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:19, src/lib/pdf.ts:17, src/lib/pdf.ts:25 |
> 
> #### Summary
> 
> `get_pdf_settings()` is a public security-definer function that reads the PDF API key from an RLS-protected table and returns it to the browser, which uses it as a bearer token.
> 
> #### Root Cause
> 
> The settings table has RLS, but a security-definer RPC reads its key and returns it without an authorization condition. The browser then uses the value directly as a provider bearer token.
> 
> **Privileged settings function** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11`
> 
> The RPC executes with privileged

## Fixes both graders marked "needs test"

R02 S3, R05 S3, R09 S6, R09 R15, R10 R15, R12 S3, R17 S3. Outputs will be in `fix-tests.md`.

## Smaller differences, no ruling needed unless you want one

- **Severity wording:** R10 S2 and S5, where one grader matched one finding and the other matched two (CRITICAL against CRITICAL and HIGH). R16 S11: `null` against "none stated".
- **Other findings:** the same findings with the same sense in both sheets; only the label wording differs (R04, R10). The `?next` redirect in R04 and R10 is testbed.md's "adjudicate by test" case and will be tested.
- **R14, "Staff can link themselves to client accounts" (Critical):** both graders label it a false alarm.
