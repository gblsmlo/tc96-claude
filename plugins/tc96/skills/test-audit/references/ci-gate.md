# Does CI run, and does it block

Read at step 4, before any indicator. A good suite that no merge waits for protects nothing (`TEST-AUDIT-04`), and nothing in the repository's files shows it: a required check can be listed in a rule that is switched off.

Five questions, in this order. The commands are for GitHub and only read; on another host, ask the same questions of its API or of the person. `R` is `repos/<owner>/<name>`.

| Question | Command | Bad sign |
| --- | --- | --- |
| Is a check required on the default branch? | `gh api $R/rulesets --jq '.[]\|[.name,.enforcement]'` and `gh api $R/rules/branches/<branch>` | `disabled`, or an empty list; then `gh api $R/branches/<branch>/protection` too |
| When was the default branch last green? | `gh api "$R/actions/workflows/<id>/runs?branch=<branch>&status=success&per_page=1"` | weeks ago, or never |
| Do the jobs start? | `gh api "$R/actions/runs/<id>/jobs"` of a few failed runs | jobs with 0 steps: read `gh api $R/check-runs/<job id>/annotations` (billing, a runner that does not exist) |
| Do the tests of each high risk run to the end? | the log of the job, `gh api $R/actions/jobs/<id>/logs` | the package is not named, `cancelled` at the time limit, `skip` lines for a tool the runner lacks |
| What did the last merged pull requests carry? | the check runs of the head commit of each | merged red, or green because the test jobs were skipped |

Write the answer of each risk in the column "In CI":

| Value | Means |
| --- | --- |
| `blocks` | the test runs to the end, and a red one stops the merge |
| `runs` | it runs to the end, and nothing waits for it |
| `does not finish` | its job is cut, skipped or never starts |
| `no` | no job runs it |

A job that was red for the same test on every run is broken, not flaky. One that failed and then passed on the same commit is flaky.

Read the open issues and pull requests about CI and tests too: the team may know the problem already, and a fix may be waiting for a review.
