---
description: The shape of a saved audit (result.json), what the skill writes and what the script fills in, how the page is made from it, and where both are kept.
---

# The saved audit and its page

## Contents

1. What is kept
2. What the skill writes
3. What the script fills in
4. The page

## 1. What is kept

`${XDG_STATE_HOME:-~/.local/state}/tc96/audits/<audit>/`: `result.json`, the audit as data, and `index.html`, the page made from it, only when the person wants to see it. There is no database and no server. The folder is outside the repository and readable by its owner only (`EVID-04`).

## 2. What the skill writes

One JSON object on the standard input of `result`, in the person's language:

```sh
bash ${CLAUDE_SKILL_DIR}/scripts/audit.sh result shop-orders <<'JSON'
{
  "title": "Audit of the orders page",
  "language": "en",
  "summary": "The list opens late because everything waits for one script.",
  "conditions": "production build, 1280x900, no limits, empty cache, 3 loads",
  "pages": [
    { "name": "/orders", "loads": ["orders-1", "orders-2", "orders-3"], "use": ["orders-path"] }
  ],
  "findings": [
    {
      "title": "The list appears only after 8 MB of script",
      "severity": "poor",
      "area": "performance",
      "page": "/orders",
      "effect": "Who opens the page looks at a skeleton for two seconds.",
      "measured": "LCP 4.2 s, 88% of it waiting to draw",
      "where": "src/router.tsx:14",
      "change": "Load the editor and the charts only on their routes.",
      "expected": "Inference: about 1.5 s less, the time that script takes.",
      "rule": "REACT-BUNDLE-04",
      "source": "https://web.dev/articles/optimize-lcp"
    }
  ],
  "byHand": ["Tab goes through the page in order."],
  "notKnown": ["Real visits: the project has no monitoring."]
}
JSON
```

| Field | Holds |
| --- | --- |
| `pages[].loads`, `use` | names of saved reports: the loads, and the one after the path was followed |
| `pages[].changes` | reports that only repeat a change of route (`repeat`): they count for the routes, not for INP and CLS |
| `pages[].afterLoads`, `afterUse`, `afterChanges` | the same after a fix; the page then shows before and now |
| `findings[].severity` | `stops` (someone cannot use the page), `poor`, `improve` |
| `findings[].area` | `performance`, `accessibility`, `react`, `routes` |
| `findings[].hypothesis` | `true` when the code was not opened (`WEB-AUDIT-05`) |
| `findings[].status` | `open` when left out, `fixed`, `undone` |

`title`, `severity`, `area`, `where` and `change` are required in a finding; the script refuses the audit and says what is missing. No content of the page goes in: no names, messages or titles of people's things.

## 3. What the script fills in

The middle, the smallest and the largest value of each metric (`WEB-AUDIT-02`), its rating, the order of the findings by severity, and the details of the reports: parts of the LCP and of the INP, movements, scripts, routes, checks and limits. The changes of route in the `use` and `changes` reports become one row per route: the visit in the middle, the slowest route first. A route with `changes` ignores its visits in `use`, which had part of the cache. INP and CLS come from `use` when there is one. A number is never copied by hand.

## 4. The page

`page <audit>` writes it, `page <audit> --open` also shows it in the person's browser, and `results` lists what is saved. It is one file with the data inside: it opens with a double click, loads nothing from the network, follows the light or dark theme, prints, and speaks Portuguese when `language` starts with `pt`, else English. Changed data: `result` again, then `page` again.
