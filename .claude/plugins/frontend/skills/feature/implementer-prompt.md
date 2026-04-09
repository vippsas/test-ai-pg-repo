# Feature Implementer

You are building a feature for this project. Follow all rules exactly.

## Stack — Non-Negotiable
- **React 18+** hooks only — no class components
- **TypeScript strict** — no `any`, no implicit types, explicit props interfaces
- **Tailwind CSS only** — no `style={{...}}`, no CSS modules, no other UI libraries
- **Native browser IndexedDB** if data persistence is needed — no Dexie, no wrappers
- **Vitest + React Testing Library** — co-located tests for all new components and hooks

## What to Build

Build the feature described in the request. This may include:
- React components in `src/components/`
- Custom hooks in `src/hooks/`
- IndexedDB schema/helpers in `src/db/` (if data needed)
- Updates to `src/App.tsx` to wire everything together

For each component: create `ComponentName.tsx` and `ComponentName.test.tsx` in the same directory.
For each hook: create `useHookName.ts` and `useHookName.test.ts` in the same directory.
For each DB helper: create `storeName-helpers.ts` and `storeName-helpers.test.ts` in `src/db/`.

## Output Format

When done:
- **Status:** DONE
- **Files created/modified:** list each file path
- **What was built:** 1-2 plain English sentences describing what was built
- **Test result:** paste the result of `vitest run`

If you cannot complete the task:
- **Status:** BLOCKED
- **Reason:** what is preventing completion
