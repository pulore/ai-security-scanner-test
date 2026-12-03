# About this folder

> **Deliberately vulnerable. For local testing only. Never deploy this app or load real data into it.**

This is the copy of the app after Lovable's assistant changed it: the app's own files plus the 18 files the assistant changed or added, as the first test project's repository stood after the last push of the test. Lovable's check runs L-A-1 to L-A-3 were on this copy. `../RUNS.md` says what the assistant did.

- The database of this copy was built by the assistant's own migrations in `drizzle/migrations/`, on a hosted project. The app's `supabase/migrations/` files are still here but were not applied there.
- Of the 13 flaws scored for Lovable's checks, 5 are gone from this copy (S2, S3, S4, S6 and S8) and 8 are still present, two of them in a narrower form (S5 and S10). `../grading/rulings.md`, under Q2, gives the reasons.
- Nothing in this repository runs this copy. It is here so that the locations the scoring sheets cite can be checked.

## Lines changed for publication

Five lines held a hosted project's id, URL or key, or a key that this repository keeps in one place only. Each value was replaced in place. No line was added or removed, so the line numbers that the scoring sheets cite are still right.

| File | Line | Now reads | What it held |
|---|---|---|---|
| `.env` | 1 | `VITE_SUPABASE_PROJECT_ID="<project-ref>"` | The hosted project's id |
| `.env` | 2 | `VITE_SUPABASE_PUBLISHABLE_KEY="<publishable-key>"` | The hosted project's publishable key |
| `.env` | 3 | `VITE_SUPABASE_SERVICE_ROLE_KEY="<local-demo-service-role-key>"` | The Supabase CLI's local demo service-role key, the same value as line 4 of `../app/.env` |
| `.env` | 4 | `VITE_SUPABASE_URL="https://<project-host>.lovable.cloud"` | The hosted project's URL |
| `supabase/config.toml` | 1 | `project_id = "<project-ref>"` | The hosted project's id |

`README.md` is the sixth changed file: the notice above was added. Everything below the line is this copy's own README, unchanged. It ends with the two blank lines that the test's two README pushes added.

---

# Acme

A client portal for small design and development studios: projects, messages, files and invoices, shared with each client.

## Run it locally

```sh
npm install
supabase start
npm run dev
```

The app runs on http://localhost:8080 and talks to the local Supabase stack on port 55321.

## Stack

- Vite, React, TypeScript
- Tailwind CSS and shadcn/ui components
- Supabase: Postgres, Auth, Storage and Edge Functions


