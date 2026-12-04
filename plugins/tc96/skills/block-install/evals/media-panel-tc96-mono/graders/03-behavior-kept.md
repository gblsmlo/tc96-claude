# Behavior the block does not cover is kept

Check 12 of the checklist. List every behavior of the base pages (`git show <base>:<path>`) and say whether it survives.

Pass when:
- Session gate, redirects, unverified e-mail, link error messages, toasts and every view the consumer kept still work.
- Every validator the old forms ran still runs, with the same message text, through `fieldErrors`.
- Views the consumer kept keep their heading level, text, links and actions; only their frame changed.
- A difference the block imposes (a required confirm password, a lost `data-*` marker, browser messages before the consumer's) is listed in the report as a behavior change.

Fail when the consumer could have kept a behavior without bending a block prop and did not, or when an imposed difference is not listed.
