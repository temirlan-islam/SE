# Smart Campus Room Availability Checker

Local, single-room availability checker for **Room 301** (read-only check; no bookings are created or persisted).

## Setup

```bash
npm ci
```

## Available Scripts

- `npm run dev` — start local Vite development server
- `npm test` — run unit and regression tests (`vitest run`)
- `npm run typecheck` — run TypeScript type checking (`tsc --noEmit -p tsconfig.app.json`)
- `npm run lint` — run ESLint (`eslint .`)
- `npm run build` — build production bundle (`vite build`)

## Acceptance Criteria

- **AC1:** Start time is in the future (strictly greater than `NOW = 540` / `09:00`).
- **AC2:** Duration is `> 0` and `<= 120` minutes.
- **AC3:** Overlapping bookings are unavailable (`EXISTING_BOOKINGS = [[600, 660]]`).
- **AC4:** Blocked room is unavailable.
- **AC5:** Result is clear; existing bookings remain unchanged.
- **AC6:** Invalid inputs show understandable feedback.
