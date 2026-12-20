@bun-api
Feature: Bun APIs inside steps

  Scenario: Steps can use bun:sqlite
    Then a database query through bun:sqlite returns 2

  @pending
  Scenario: A pending step fails a strict run
    Then this step is pending
