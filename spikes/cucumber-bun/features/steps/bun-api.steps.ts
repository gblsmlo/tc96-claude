import { strict as assert } from "node:assert";
import { Given, Then, When } from "@cucumber/cucumber";
import { completeTask, InMemoryTasks } from "../../src/tasks.ts";

const tasks = new InMemoryTasks();

Given("que a tarefa {string} está aberta", (title: string) => {
  tasks.add({ id: title, title, done: false });
});

When("Ana conclui {string}", (title: string) => {
  completeTask(tasks, title);
});

Then("{string} aparece como feita", (title: string) => {
  assert.equal(tasks.get(title)?.done, true);
});

Then("a database query through bun:sqlite returns {int}", async (expected: number) => {
  const { Database } = await import("bun:sqlite");
  const db = new Database(":memory:");
  const row = db.query("select 1 + 1 as n").get() as { n: number };
  assert.equal(row.n, expected);
});

Then("this step is pending", () => "pending");
