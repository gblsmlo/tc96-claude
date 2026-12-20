# The examples of one spec: copy beside <feature>.md as <feature>.feature.
# How an example is written: docs/foundations/bdd.md (BDD-*). How it runs: docs/stack/typescript/cucumber.md.
@spec-<feature>
Feature: <Feature> (billing)
  As a ...
  I want ...
  So that ...

  Rule: AC-1 <the rule, as in the spec>

    @AC-1
    Example: <a vivid name>
      Given <the known state, in the past tense>
      When <one action>
      Then <the outcome a person notices>
