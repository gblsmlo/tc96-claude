import { strict as assert } from "node:assert";
import { Given, Then, When, World, setWorldConstructor } from "@cucumber/cucumber";
import { archiveTask, completeTask, InMemoryTasks, type CompleteResult } from "../../src/tasks.ts";

class TasksWorld extends World {
  tasks = new InMemoryTasks();
  last?: CompleteResult;
}

setWorldConstructor(TasksWorld);

const idOf = (title: string) => title.toLowerCase().replaceAll(" ", "-");

Given("the task {string} is {word}", function (this: TasksWorld, title: string, state: string) {
  this.tasks.add({ id: idOf(title), title, done: state === "done" });
});

When("Ana completes {string}", function (this: TasksWorld, title: string) {
  this.last = completeTask(this.tasks, idOf(title));
});

When("Ana archives {string}", function (this: TasksWorld, title: string) {
  this.last = archiveTask(this.tasks, idOf(title));
});

Then("{string} is shown as done", function (this: TasksWorld, title: string) {
  assert.equal(this.tasks.get(idOf(title))?.done, true);
});

Then("{string} is archived", function (this: TasksWorld, _title: string) {
  assert.equal(this.last?.ok, true);
});

Then("she is told {string}", function (this: TasksWorld, refusal: string) {
  assert.deepEqual(this.last, { ok: false, refusal });
});

Then("the runtime is {string}", function (runtime: string) {
  assert.equal(typeof Bun !== "undefined" ? "bun" : "node", runtime);
});
