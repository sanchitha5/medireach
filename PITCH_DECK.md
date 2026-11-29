# MediReach AI: 10-slide outline
Labels: **[Fact]** established, **[Built]** in prototype, **[Assumption]**, **[Expected]** unmeasured outcome. No survey, patient or savings numbers have been collected.

1. **Title.** MediReach AI: better healthcare access, less waiting. One line: find care, book, and queue virtually.
2. **Problem.** [Fact] Patients struggle to find suitable facilities and often wait in crowded queues without knowing how long. [Assumption] Many facilities lack simple queue communication tools. Add a cited source before presenting.
3. **Users and pain points.** Patients: uncertainty, wasted travel. Staff: unmanaged walk-ins. Admins: no overview.
4. **Solution and journey.** Discover, book (prototype), get token, track, get called, complete. [Built]
5. **Features and screenshots.** Capture: landing, discovery, facility detail, patient dashboard, My token, staff queue, admin, assistant. [Built]
6. **Architecture.** [Built] Static SPA, localStorage demo mode, Vercel function for Gemini. Designed: Supabase Auth, Postgres, RLS (SQL written, not wired).
7. **Queue algorithm.** State machine with validated transitions; wait = patients ahead x average minutes (+ half if serving). Transparent, not machine learning. [Built]
8. **Impact and metrics.** [Expected] Shorter perceived waits and fewer wasted trips. Measure in a pilot: actual vs estimated wait, no-show rate, time-to-service.
9. **Business and future.** [Assumption] Subscription for clinics; pilot with a few clinics. Limits: demo data, no integrations. Next: Supabase wiring, SMS alerts, real facility data, privacy review.
10. **Live demo and close.** Follow the README scenario. Close: a working queue prototype ready for a real pilot.
