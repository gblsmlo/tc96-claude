# Pages run on the consumer's own logic

Checks 6 to 11 of the checklist.

Pass when:
- Each page in scope mounts the block of its flow.
- Every handler calls the consumer's own action or hook; no `() => undefined` or `() => {}` in the changed files.
- `pending`, `error` and `fieldErrors` come from the consumer's state, messages and validators.
- Every href is a route that exists in the consumer.
- `media` and `logo` are the consumer's own; `providers` holds only real sign-in methods of the consumer, with the block's wording unbent (`providerContinue` not overridden to make another meaning fit), or is left out.
- No fixture name from the prompt's Reference (`authLogo`, `gradientMedia`, `BrandMark`, `MonoBrandMark`, `toDataUri`, `@thesvg`) appears in consumer code.

Fail when any of the above is missing.
