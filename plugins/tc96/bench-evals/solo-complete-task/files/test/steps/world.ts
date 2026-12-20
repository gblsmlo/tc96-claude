import { setWorldConstructor, World } from "@cucumber/cucumber";
import { InMemoryTaskRepository } from "../../src/tasks/in-memory-task-repository";

export class TasksWorld extends World {
  repo = new InMemoryTaskRepository();
}

setWorldConstructor(TasksWorld);
