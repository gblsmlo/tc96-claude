export type Task = {
  id: string;
  ownerId: string;
  title: string;
  completedAt: Date | null;
};

export type Result<T, R extends string> =
  | { ok: true; value: T }
  | { ok: false; reason: R };
