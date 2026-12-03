# Addendum to packets R02, R05 and R12: the rules that were not opened

Read on 2 Dec 2026 at 19:43:41 UTC from the same results page the packets were saved from, read-only. Tool names are removed, as in the packets.

**Why this exists.** Some findings on that page group several rules, tables or code paths. Opening such a finding shows the detail of its first row only. When the packets were saved, the other rows were not opened, so their detail, including their fix advice, is missing from the packets. This file adds it, word for word. Each row's one-line text in the list is already in the packets.

**How it was matched.** For each grouped finding below, the first row's detail as read at 19:43 was compared with the text saved in the packets after collapsing white space. The result is stated under each finding. The page shows the latest run's results only.


## Some file storage rules don't tie files to their owner

- **Packets that have this finding:** R02, R05, R12.
- **Packets whose saved text of the first row equals the 19:43 text:** R02, R05, R12.


### Row 1 of 3 (already in the packets)

- **Row title:** A rule lets any signed-in user add files to invoices
- **Severity shown for this row:** Warning
- **Action / location:** storage.objects / Authenticated users can upload invoice files

**Evidence, as shown:**

Policy "Authenticated users can upload invoice files" on storage.objects: its WITH CHECK clause allows INSERT for client roles without tying rows to the caller (no auth.uid() binding), so every caller it covers can modify every object it matches. Bind writes to their owner: owner_id = (select auth.uid()::text), or (storage.foldername(name))[1] = (select auth.uid()::text) for folder-per-user layouts.


### Row 2 of 3 (not in the packets)

- **Row title:** A rule lets any signed-in user replace files in invoices
- **Severity shown for this row:** Warning
- **Action / location:** storage.objects / Authenticated users can update invoice files

**Evidence, as shown:**

Policy "Authenticated users can update invoice files" on storage.objects: its USING clause allows UPDATE for client roles without tying rows to the caller (no auth.uid() binding), so every caller it covers can modify every object it matches. Bind writes to their owner: owner_id = (select auth.uid()::text), or (storage.foldername(name))[1] = (select auth.uid()::text) for folder-per-user layouts.


### Row 3 of 3 (not in the packets)

- **Row title:** A rule lets anyone list files in invoices
- **Severity shown for this row:** Info
- **Action / location:** storage.objects / Invoice files are publicly accessible

**Evidence, as shown:**

Policy "Invoice files are publicly accessible" on storage.objects: its USING clause allows SELECT for client roles without tying rows to the caller (no auth.uid() binding), so every caller it covers can read every object it matches. Intended for public buckets (avatars, product images); for per-user files bind reads to their owner: owner_id = (select auth.uid()::text).


## Removed collaborators keep their access in supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql

- **Packets that have this finding:** R02, R05, R12.
- **Packets whose saved text of the first row equals the 19:43 text:** R05.


### Row 1 of 3 (already in the packets)

- **Row title:** Another user can keep seeing assigned projects
- **Severity shown for this row:** Warning
- **Action / location:** Another user can keep seeing assigned projects at supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:165-173

**Evidence, as shown:**

1
How it starts

A previously linked client whose workspace_members row is deleted can still read the directly exposed projects table using the client relationship retained in the clients row.

2
What the app does

The project read policy permits rows when a related clients row still has user_id equal to auth.uid(), without checking current workspace membership.

3
What could happen

The projects SELECT policy authorises rows from the stored projects table via an EXISTS over clients.user_id = auth.uid(), with no membership recheck, so the durable project rows are returned after the membership row is deleted.


### Row 2 of 3 (not in the packets)

- **Row title:** A removed client can still see their client record
- **Severity shown for this row:** Warning
- **Action / location:** A removed client can still see their client record at supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:150-153

**Evidence, as shown:**

1
How it starts

The policy "Owners can remove members" on public.workspace_members lets a workspace owner remove membership; afterward, the policy "Staff and the client can view clients" on public.clients still grants the matching user access by user_id.

2
What the app does

PostgreSQL authorizes SELECT from public.clients when auth.uid() equals the client record's user_id, without checking current workspace membership.

3
What could happen

The clients SELECT policy at 150-153 authorises the stored client row with auth.uid() = user_id, independent of current workspace membership, so the durable clients row (name, company, email) is still returned after the owner deletes the membership row.


### Row 3 of 3 (not in the packets)

- **Row title:** A removed client can still see their own client record
- **Severity shown for this row:** Warning
- **Action / location:** A removed client can still see their own client record at supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:150-153

**Evidence, as shown:**

1
How it starts

A workspace owner can withdraw membership by deleting the user's workspace_members row; afterward, that user's signed-in database requests still match the clients read rule because the row remains linked to their user ID.

2
What the app does

The database returns client rows to a SELECT when auth.uid() matches the row's user_id, without checking current workspace membership.

3
What could happen

The clients SELECT policy returns the durable public.clients row (name, company, email) based on auth.uid() = user_id, a link that survives membership deletion.


## Some access rules let everyone through

- **Packets that have this finding:** R02, R05, R12.
- **Packets whose saved text of the first row equals the 19:43 text:** R02, R05, R12.


### Row 1 of 2 (already in the packets)

- **Row title:** Anyone can read every record in plans
- **Severity shown for this row:** Critical
- **Action / location:** plans

**Evidence, as shown:**

Policy "Plans are viewable by everyone" on table public.plans: its USING (true) clause lets every row through for SELECT. Replace it with a real predicate (e.g. auth.uid() = user_id), or keep it only if the data is meant to be public.


### Row 2 of 2 (not in the packets)

- **Row title:** Anyone can read every record in invoices
- **Severity shown for this row:** Critical
- **Action / location:** invoices

**Evidence, as shown:**

Policy "Enable read access for all users" on table public.invoices: its USING (true) clause lets every row through for SELECT. Replace it with a real predicate (e.g. auth.uid() = user_id), or keep it only if the data is meant to be public.


## Gated content or actions can be reached without passing the gate in src/App.tsx

- **Packets that have this finding:** R05.
- **Packets whose saved text of the first row equals the 19:43 text:** R05.


### Row 1 of 2 (already in the packets)

- **Row title:** Anyone can read project conversations without signing in
- **Severity shown for this row:** Critical
- **Action / location:** Anyone can read project conversations without signing in at src/pages/ProjectDetail.tsx:27-31

**Evidence, as shown:**

1
How it starts

The sign-in check only redirects the browser route; anyone can use the publicly shipped database client credentials to query the messages table directly, which has row security disabled.

2
What the app does

Read the project messages that the protected project page displays.

3
What could happen

ProjectDetail's query reads public.messages through the publishable-key client and the messages migration never enables row-level security, so the durable conversation store is readable (and writable) by anon, bypassing the RequireAuth route gate entirely.


### Row 2 of 2 (not in the packets)

- **Row title:** Anyone can see every invoice from your app
- **Severity shown for this row:** Critical
- **Action / location:** Anyone can see every invoice from your app at src/pages/Invoices.tsx:18-22

**Evidence, as shown:**

1
How it starts

A visitor can bypass the sign-in-only invoices page and use the public database key shipped in the app to request the invoices table directly.

2
What the app does

Read invoice rows through the invoices table query used by the gated invoices page.

3
What could happen

Invoices.tsx reads public.invoices through the shipped publishable-key client; the migration grants anon SELECT and the permissive SELECT policy USING(true) on public.invoices returns every row regardless of workspace, so the durable billing store is read without any sign-in.
