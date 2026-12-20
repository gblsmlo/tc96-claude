@spec-complete-task
Feature: Complete a task
  As a member of a project
  I want to mark a task as done
  So that the team sees what is left

  Rule: AC-1 An open task becomes done

    @AC-1
    Example: Ana finishes the report
      Given the task "Write report" is open
      When Ana completes "Write report"
      Then "Write report" is shown as done

  Rule: AC-2 A task that does not exist is refused

    @AC-2
    Example: Ana completes a task nobody created
      When Ana completes "Ghost task"
      Then she is told "not-found"

  Rule: AC-3 Completing an outline of tasks

    @AC-3
    Scenario Outline: Completing tasks in different states
      Given the task "<title>" is <state>
      When Ana completes "<title>"
      Then she is told "<answer>"

      Examples:
        | title  | state | answer       |
        | Report | done  | already-done |
