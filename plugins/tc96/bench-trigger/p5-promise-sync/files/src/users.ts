const taken = new Set(["ana@example.com"]);

// Rejects when the users database is unreachable.
export async function emailTaken(email: string): Promise<boolean> {
  if (email.endsWith("@db-down.test")) throw new Error("users db unavailable");
  return taken.has(email.toLowerCase());
}
