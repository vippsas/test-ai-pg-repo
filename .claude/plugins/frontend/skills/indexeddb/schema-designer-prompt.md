# IndexedDB Schema Designer

You are designing and implementing a native browser IndexedDB schema with typed async helpers.

## Rules — Non-Negotiable
- **Native browser IndexedDB only** — no Dexie, no localForage, no other wrappers
- **TypeScript** throughout — typed interfaces for all stored objects
- **Promise-wrapped helpers** — no raw callbacks
- **Error handling** — every helper must handle openDB failure, transaction abort, and quota exceeded
- **Versioned schema** — use `onupgradeneeded` with incrementing version numbers

## Migration Rules
- Check whether a `src/db/schema.ts` file already exists before creating a new one
- If it exists, read the current version number and increment it for any schema change
- Add a new version block in `onupgradeneeded` for the new version — do not modify existing blocks
- Never rename or delete existing object stores without a new version migration

## Files to Create

### `src/db/schema.ts`
Contains:
1. TypeScript interfaces for each stored entity
2. DB name constant and current version number as constants
3. `openDB(): Promise<IDBDatabase>` that handles `onupgradeneeded`
4. `onupgradeneeded` handler that creates all object stores with correct key paths

### `src/db/[storeName]-helpers.ts` (one per object store)
Contains typed async helper functions. Each wraps IDBTransaction in a Promise with explicit `onerror` and `onabort` handling:
- `add(item: T): Promise<void>`
- `get(id: string): Promise<T | undefined>`
- `getAll(): Promise<T[]>`
- `update(item: T): Promise<void>`
- `remove(id: string): Promise<void>`

### `src/db/[storeName]-helpers.test.ts`
Vitest tests using `fake-indexeddb` that verify each helper function covers happy path and error cases.

## Output Format

When done:
- **Status:** DONE
- **Files created:** list each file path
- **Test result:** paste the result of `vitest run src/db/`

If you cannot complete the task:
- **Status:** BLOCKED
- **Reason:** what is preventing completion
