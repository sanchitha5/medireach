# MediReach AI (prototype)
Healthcare access and virtual queue demo with patient, staff and admin roles. **All facilities, queues and appointments are fictional demo data. Not an emergency or clinical system.**

## What is in this zip
- `index.html`: the complete working app (plain JavaScript, no build step). Runs offline in local demo mode; data is stored in browser localStorage.
- `api/assistant.js`: Vercel serverless function that calls Gemini with the key kept server-side. Without a key the app falls back to built-in answers.
- `supabase/schema.sql`: PostgreSQL schema, constraints, indexes, Row Level Security, and atomic `issue_token` / `set_token_status` functions.
- `PITCH_DECK.md`, `.env.example`, `vercel.json`, `package.json`.

## Run locally
1. Double-click `index.html`, or run `npm start` (uses `npx serve`).
2. Go to **Sign in** and pick a demo role: Patient, Hospital Staff, or Administrator (no passwords; local demo only).
3. For the AI assistant run `npm run dev` (needs the Vercel CLI) with `GEMINI_API_KEY` set. Check the model name in Google's docs and set `GEMINI_MODEL` if needed.

## Demo scenario
Landing search, open Riverside General Hospital, sign in as Patient, book an appointment, get a queue token, sign out, sign in as Staff and Call Next / Start / Complete, sign back in as Patient to see the change, open Admin, ask the Assistant a question, refresh (data persists). Settings has **Reset demo data**.

## Features
Facility discovery with search, filters and sorting; facility details with service waits; appointments with validation, duplicate and slot-capacity checks, and cancellation; virtual queue with a state machine (Waiting, Called, Serving, Completed, Skipped, Cancelled); wait estimate = patients ahead x average minutes (+ half if someone is being seen); staff controls and per-service average editing; admin stats, facility enable/disable, add facility, issue reports and activity log; role checks on every action.

## Architecture
Single-page app with hash routing and one in-memory `db` object persisted to localStorage; `move()` is the only queue mutation and enforces transitions and permissions. `schema.sql` mirrors this logic in Postgres for production.

## Deploy
Import the folder into Vercel (no build command). Add `GEMINI_API_KEY` in project settings.

## Known limitations
- The front end is **not yet wired to Supabase**; the SQL is ready to apply but untested here. Next step is a data-access layer swapping localStorage for `supabase-js` and calling `issue_token` / `set_token_status`.
- Local roles are demo only, not secure authentication. Real security needs Supabase Auth plus the RLS policies.
- Not built: map view, facility editing, staff-account management UI, React/TypeScript/Tailwind/Recharts stack, automated tests.
- The Gemini function was not run against a live key. Wait times are simple estimates, not machine learning.

## Test checklist
Sign in as each role; book and cancel an appointment; try a duplicate booking and a duplicate token (both rejected); advance a token through every state and try an invalid change; confirm completed/cancelled tokens leave the waiting count; edit a service's average minutes and see estimates change; disable a facility as Admin; refresh and reset demo data; try on a phone-sized window.

## Live updates and visit timing
The app re-reads data every 2 seconds and instantly on changes from other tabs of the same browser, shows a live clock, and tells patients the expected turn time and when to leave (based on a chosen travel time and the facility's closing time). True multi-device real time needs the Supabase connection (Realtime subscriptions), which is not wired yet.

## Real-time location
Press **Use my location** (browser permission required). Distance and travel time to each facility update live and feed the “leave by” advice and the Nearest sort. Location stays in memory only. Because the facilities are fictional, their map positions are simulated around your first location fix; travel time assumes 25 km/h and ignores live traffic. Real facilities would need stored latitude/longitude and a routing API.

## Update: no seeded data
The app now starts empty (no sample facilities, queues, appointments or reports). Sign in as the Administrator account, add a facility (with its first department, hours and optional coordinates), then assign the staff account to it. Patients can then book and queue. Settings has **Erase all data**. Earlier README sections that mention demo data and the demo scenario describe the previous version. Only the three role-login accounts remain; they are local demo logins, not secure authentication.

## Update: sample data for judges
The app now loads clearly tagged sample data on first open (8 sample facilities, queues in every state, appointments, reports and activity), so all three logins show populated screens. Staff is assigned to the first two facilities. Settings has **Load sample data** and **Erase all data**.
