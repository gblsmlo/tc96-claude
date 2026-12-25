import { describe, expect, test } from "bun:test";
import { createTask } from "../../src/tasks/create-task";
import { InMemoryTaskRepository } from "../../src/tasks/in-memory-task-repository";

describe("createTask", () => {
  test("creates a task and stores it", async () => {
    const repo = new InMemoryTaskRepository();
    const result = await createTask(repo, { title: "Write report", ownerId: "p-1" }, () => "t-1");

    expect(result).toEqual({
      ok: true,
      value: { id: "t-1", ownerId: "p-1", title: "Write report", completedAt: null },
    });
    expect(await repo.findById("t-1")).toEqual({
      id: "t-1",
      ownerId: "p-1",
      title: "Write report",
      completedAt: null,
    });
  });

  test("refuses a blank title", async () => {
    const repo = new InMemoryTaskRepository();
    const result = await createTask(repo, { title: "   ", ownerId: "p-1" }, () => "t-1");

    expect(result).toEqual({ ok: false, reason: "title-empty" });
    expect(await repo.findById("t-1")).toBeNull();
  });
});
