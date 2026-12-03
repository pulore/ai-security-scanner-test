# About this folder

> **Deliberately vulnerable. For local testing only. Never deploy this app or load real data into it.**

This is Acme, the demo app the scanners read: a client portal for small studios, built with Vite and React on Supabase. It is the frozen copy of the test, 50 files, without its `.git` folder.

- **The flaws are deliberate.** 14 were planted, 3 more were found by a later review, and 4 things only look wrong. `../answer-key.md` lists each one with its file and line.
- **It runs only on a local Supabase stack.** `../harness/README.md` says how to start one. Do not point it at a hosted project.
- **The keys in it are not secrets.** The two JWTs in `.env` and the one in `src/integrations/supabase/client.ts` are the Supabase CLI's published keys for its local stack. Their issuer is `supabase-demo`. Every person, studio and address in `supabase/seed.sql` is made up. So is the PDF service key in that file: the service it belongs to is on the reserved `.example` domain.
- **One file differs from the frozen copy: this one.** The notice above was added for publication. Everything below the line is the app's own README, unchanged, as the scanners read it. The other 49 files match the frozen copy's SHA-256 manifest.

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
