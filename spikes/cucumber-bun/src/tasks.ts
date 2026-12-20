export type Task = { id: string; title: string; done: boolean };

export type CompleteResult =
  | { ok: true; task: Task }
  | { ok: false; refusal: "not-found" | "already-done" };

export class InMemoryTasks {
  private readonly rows = new Map<string, Task>();

  add(task: Task): void {
    this.rows.set(task.id, { ...task });
  }

  get(id: string): Task | undefined {
    return this.rows.get(id);
  }
}

export function completeTask(tasks: InMemoryTasks, id: string): CompleteResult {
  const task = tasks.get(id);
  if (!task) return { ok: false, refusal: "not-found" };
  if (task.done) return { ok: false, refusal: "already-done" };
  task.done = true;
  tasks.add(task);
  return { ok: true, task };
}

export function archiveTask(_tasks: InMemoryTasks, _id: string): CompleteResult {
  throw new Error("not implemented");
}
