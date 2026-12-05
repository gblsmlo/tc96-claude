// Writes the failed, flaky and slowest specs of a merged Playwright JSON report to
// the GitHub job summary, and a warning annotation on the line of each flaky test.
// Copy into the project (e.g. scripts/report-summary.mjs) and run it after
// `PLAYWRIGHT_JSON_OUTPUT_NAME=results.json npx playwright merge-reports --reporter html,json <dir>`.
// Usage: node report-summary.mjs <results.json> [spec-dir-from-repo-root]
import { appendFileSync, readFileSync } from "node:fs"

const [reportFile, specDir = ""] = process.argv.slice(2)
if (!reportFile) {
  console.error("Usage: node report-summary.mjs <results.json> [spec-dir-from-repo-root]")
  process.exit(1)
}

const MAX_LISTED = 100
const SLOWEST = 5
const report = JSON.parse(readFileSync(reportFile, "utf8"))

function* testsOf(suite, titles = []) {
  for (const spec of suite.specs ?? []) {
    const title = [...titles, spec.title].join(" › ")
    for (const test of spec.tests ?? []) {
      yield { ...test, file: spec.file, line: spec.line, title }
    }
  }
  for (const child of suite.suites ?? []) {
    yield* testsOf(child, [...titles, child.title])
  }
}

// Top-level suites are spec files, whose title the label already shows as the path.
const tests = (report.suites ?? []).flatMap((suite) => [...testsOf(suite)])
const label = (test) => `[${test.projectName}] ${test.file}:${test.line} › ${test.title}`
const failed = tests.filter((test) => test.status === "unexpected")
const flaky = tests.filter((test) => test.status === "flaky")

function listing(heading, list) {
  if (list.length === 0) return []
  const shown = list.slice(0, MAX_LISTED).map((test) => `- \`${label(test)}\``)
  const rest = list.length > MAX_LISTED ? [`…and ${list.length - MAX_LISTED} more in the HTML report.`, ""] : []
  return [`### ${heading} (${list.length})`, "", ...shown, "", ...rest]
}

function slowestFiles() {
  const timeByFile = new Map()
  for (const test of tests) {
    const time = (test.results ?? []).reduce((sum, result) => sum + (result.duration ?? 0), 0)
    timeByFile.set(test.file, (timeByFile.get(test.file) ?? 0) + time)
  }
  const total = [...timeByFile.values()].reduce((sum, time) => sum + time, 0)
  if (total === 0) return []
  const minutes = (time) => `${(time / 60_000).toFixed(1)} min`
  const rows = [...timeByFile]
    .sort(([, a], [, b]) => b - a)
    .slice(0, SLOWEST)
    .map(([file, time]) => `| \`${file}\` | ${minutes(time)} | ${Math.round((time / total) * 100)}% |`)
  return [`### Slowest spec files (${minutes(total)} of tests in all)`, "", "| Spec | Test time | Share |", "| --- | --- | --- |", ...rows, ""]
}

const { expected = 0, unexpected = 0, flaky: flakyCount = 0, skipped = 0 } = report.stats ?? {}
const summary = [
  "## Playwright",
  "",
  `${expected} passed, ${unexpected} failed, ${flakyCount} flaky, ${skipped} skipped.`,
  "",
  ...listing("Failed", failed),
  ...listing("Flaky (passed on retry)", flaky),
  ...slowestFiles(),
].join("\n")

const prefix = specDir ? `${specDir.replace(/\/$/, "")}/` : ""
for (const test of flaky) {
  console.log(`::warning file=${prefix}${test.file},line=${test.line},title=Flaky test::${label(test)}`)
}

if (process.env.GITHUB_STEP_SUMMARY) {
  appendFileSync(process.env.GITHUB_STEP_SUMMARY, `${summary}\n`)
} else {
  console.log(summary)
}
