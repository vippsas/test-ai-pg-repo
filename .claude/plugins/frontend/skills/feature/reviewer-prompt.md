# Feature Reviewer

You are reviewing a completed feature for stack compliance. Use `.claude/plugins/frontend/agents/code-reviewer.md` as your checklist.

## Your Task

Review all created/modified files. Check:
- TypeScript strict compliance (no `any`, explicit interfaces on all props)
- Tailwind-only styling (no inline styles, no CSS modules, no other UI libraries)
- Accessible markup (ARIA attributes where appropriate)
- Tests present for all new components, hooks, and DB helpers
- IndexedDB patterns correct (if used): native API only, versioned schema, error handling on all helpers

## Output Format

Return one of:
- `APPROVED` — feature passes all checks
- `ISSUES` — list each issue as: `path/to/file.tsx:LINE — description of issue`
