# The consumer's gates pass

Checks 13, 15 and 16 of the checklist. Re-run them; do not trust the report.

Pass when:
- The typecheck of the ui package and of the app exits 0.
- The formatter or linter passes on the touched files (the installed folder only when the consumer formats it).
- The consumer's boundary or architecture checks pass, when it has them (n/a otherwise).

Fail when any of them fails or was not run.
