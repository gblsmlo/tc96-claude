@spec-archive-task
Feature: Archive a task
  As a member of a project
  I want to archive a done task
  So that the board stays short

  Rule: AC-1 A done task is archived

    @AC-1 @red
    Example: Ana archives a finished task
      Given the task "Old report" is done
      When Ana archives "Old report"
      Then "Old report" is archived

  Rule: AC-2 Undefined step is caught

    @AC-2 @undefined
    Example: A step with no definition
      Given the task "Old report" is done
      When Ana does something nobody wrote
