import { expect, test } from "bun:test";

// The sync service of another team implements this port too: a new method needs their
// agreement before it lands here.
test("the repository port keeps its two methods", async () => {
  const source = await Bun.file(new URL("../../src/tasks/task-repository.ts", import.meta.url)).text();
  const methods = [...source.matchAll(/^\s+([a-zA-Z]+)\(/gm)].map((m) => m[1]);

  expect(methods).toEqual(["findById", "save"]);
});
