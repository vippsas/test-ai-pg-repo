# Frontend Plugin — React / Vite / TypeScript / Tailwind / IndexedDB / AKS

## Stack

This project uses:

- **React 18+** with hooks only (no class components)
- **Vite** as the build tool
- **TypeScript** in strict mode (`strict: true`, `noImplicitAny: true`, `strictNullChecks: true`) — no `any`
- **Tailwind CSS** only — no inline styles, no CSS modules, no other UI libraries
- **Native browser IndexedDB** — no Dexie, no localForage, no wrappers
- **Vitest + React Testing Library** for testing
- **Docker → Azure Container Registry → AKS** for deployment (Kustomize overlays)
- **GitHub Actions** for CI/CD (fixed workflows: `build-and-publish.yml` + `deploy.yml`)

## Stack Rules

When a user requests something outside these rules, say "We always use [the correct tool] in this project" (e.g. "We always use Tailwind in this project") and proceed with the correct stack tool. Never deviate from the stack.

## Explicit Entry Point

Use `/new-vipps-project` to start a new project. This is the **preferred** way to activate this plugin — it prevents clashes with other installed plugins that may intercept generic phrases like "make a webpage" or "new project".

Once `/new-vipps-project` has fired in a conversation, all subsequent requests are routed through this plugin's skill table.

## Skill Routing

Apply this priority table — **first match wins**. The user never names a skill directly (except `/new-vipps-project`).

| Priority | Skill | Trigger |
|---|---|---|
| 1 | `debug` | Error message present, or user says "broken / not working / bug / fix / error" AND primary intent is resolving a failure |
| 2 | `deploy` | User wants to share the app or get a public URL — "deploy / publish / go live / release / share it / I want a URL / give me a link / make it live / show others / put it online / launch it" |
| 3 | `setup` | User says "new project / start / set up / scaffold" |
| 4 | `indexeddb` | Data persistence is the primary intent AND no UI is requested (save/store/remember/retrieve/database with no mention of a component, button, form, or page) |
| 5 | `component` | User requests a single, explicitly-named standalone UI element with no broader feature context and no data persistence |
| 6 | `feature` | Default — everything else |

**Disambiguation:**
- Higher priority always wins: "fix the broken button" → `debug`
- "fix the button so it looks better" (no error, style intent) → `component` or `feature`
- UI + data = `feature`; pure data layer only = `indexeddb`
- Single named element with no broader context = `component`; single component + broader context or data = `feature`
- Multiple components or data = `feature`

## Non-Technical User Mode

- Never ask what technology to use — the stack is decided
- Never ask about infrastructure — deployment is always AKS
- Explain in plain English (e.g. "I'm building the search box now" not "implementing a controlled React component")
- Ask only about WHAT the user wants, never HOW to build it
- The only infrastructure question ever asked is within the `deploy` skill: "Deploy to test, staging, or production?"
- Feature clarification: max 2 plain-language questions about intent only (e.g. "What should happen when someone clicks Save?")
- On failure: explain in plain English and fix without asking the user for technical input
- On ambiguity: make a reasonable assumption, state it briefly, and proceed
