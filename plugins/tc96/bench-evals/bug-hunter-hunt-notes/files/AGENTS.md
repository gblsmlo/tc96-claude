# shop

Small order desk. Bun, no framework. `bun run dev` serves http://localhost:4310 (`PORT` changes it). `bun test ./test/<file>.test.ts` runs one test file.

- `src/store.ts`: orders in memory.
- `src/orders.ts`: the use-cases.
- `src/server.ts`: the HTTP routes and the page.
- `src/client.ts`: what runs in the browser.
