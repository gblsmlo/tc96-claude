import type { Result, Task } from "./task";
import type { TaskRepository } from "./task-repository";

export async function createTask(
  repo: TaskRepository,
  input: { title: string; ownerId: string },
  ids: () => string,
): Promise<Result<Task, "title-empty">> {
  const title = input.title.trim();
  if (title === "") return { ok: false, reason: "title-empty" };
  const task: Task = { id: ids(), ownerId: input.ownerId, title, completedAt: null };
  await repo.save(task);
  return { ok: true, value: task };
}
