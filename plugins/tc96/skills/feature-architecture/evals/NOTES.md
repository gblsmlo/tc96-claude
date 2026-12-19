# feature-architecture — eval notes

Results of each eval run and what is still open.

## How to run

The skill reads `docs/architecture/feature-architecture.md`, outside its own
folder. Run the cases with the whole plugin loaded, or the sandbox blocks that
read ("Operation not permitted"). `--eval-dir` refuses a folder inside
`skills/` and a name that starts with a dot, so copy the cases to a plain
folder under the plugin for the run and delete it afterwards:

```bash
cp -R plugins/tc96/skills/feature-architecture/evals plugins/tc96/fa-evals-tmp
claude plugin eval plugins/tc96 --eval-dir fa-evals-tmp --scaffold --allow-tools Bash Write Edit --trust-plugin --no-publish --runs 3 -j 2
rm -rf plugins/tc96/fa-evals-tmp
```

Trigger phrases run with the skill-creator `run_eval` script and
`--num-workers 1`. With two workers, two temporary copies of the skill exist
at once under different names, and a run that picks the other copy counts as
"not triggered".

## Runs

### 2026-12-18

Claude 2.1.341, agent model claude-opus-5-5, judge haiku, 3 runs per case,
with the tc96 plugin and without it. 415 s, USD 4.31.

| Case | With | Without | Delta |
| --- | --- | --- | --- |
| `audit-horizontal-monorepo` | 1.00 | 0.48 | +0.52 |
| `create-screen-is-not-a-capability` | 0.93 | 0.27 | +0.67 |
| Mean | 0.97 | 0.37 | +0.60 |

The only grader that failed with the plugin:
`create-screen-is-not-a-capability` · 05 asks before acting, 2/3.

Trigger phrases (`trigger-queries.json`), one worker, 3 runs each: 10/10
passed, the same as the previous description.

Earlier the same day, with the skill folder alone as the target, the mean was
0.80 against 0.38: the note was blocked in 3 of 6 runs, and the grader "no file
is changed" failed in every run because the judge reads only the last
message. It was replaced by 01-the-report-states-no-file-changed.

## Future tests

- A create case that writes a new capability after the person agrees, and
  checks the boundary rules fail on a planted case.
- A single-capability repository, where the skill cites § 14 and creates
  nothing.
