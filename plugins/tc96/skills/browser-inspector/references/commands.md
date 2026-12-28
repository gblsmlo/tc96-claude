---
description: The commands of browser.sh by question, with what each one returns and the limits seen on chrome-devtools-mcp 1.17.0.
---

# Commands

`browser.sh` stands for `bash ${CLAUDE_SKILL_DIR}/scripts/browser.sh`. `<p>` is
the page number `new_page` prints; the first page opened is 2, since 1 is
`about:blank`.

## Contents

1. Session
2. Follow a path
3. Read what happened
4. See a value without editing the code
5. Make a request fail, or answer something else
6. Measure
7. Limits

## 1. Session

| Do | Command |
| --- | --- |
| is the app up | `browser.sh up <url>` |
| start, stop, is one running | `browser.sh start`, `browser.sh stop`, `browser.sh status` |
| start with one more origin | `browser.sh start --allow https://staging.example.com` |
| start with a window a person can see and use | `browser.sh start --headed` |
| let the pages load files from any origin, for an audit | `browser.sh start --resources` |

A session ends by itself after 10 minutes without a command, 60 with a window. The next command
then says `no browser is running`: start again and follow the path again.

## 2. Follow a path

| Do | Command |
| --- | --- |
| open | `browser.sh new_page <url>` |
| uids of the elements | `browser.sh take_snapshot <p>` |
| click, and see the page after it | `browser.sh click <p> <uid> --includeSnapshot` |
| double click | `browser.sh click <p> <uid> --dblClick` |
| fill a field or pick an option | `browser.sh fill <p> <uid> '<value>'` |
| a key | `browser.sh press_key <p> Enter` |
| go to, back, reload | `browser.sh navigate_page <p> --url <url>`, `--type back`, `--type reload` |
| answer a dialog | `browser.sh handle_dialog <p> accept` |
| a phone screen | `browser.sh emulate <p> --viewport 390x844x3,mobile,touch` |
| dark mode, slow processor | `browser.sh emulate <p> --colorScheme dark`, `--cpuThrottlingRate 4` |

Uids change when the page does: take a new snapshot after each action. Each
`emulate` call replaces the one before, so give all its options at once.

## 3. Read what happened

| Question | Command |
| --- | --- |
| errors and logs since the last navigation | `browser.sh list_console_messages <p>` |
| where an error comes from | `browser.sh get_console_message <p> <msgid>`: the stack, at source lines when the bundle has a source map |
| requests since the last navigation | `browser.sh list_network_requests <p>` |
| one request: headers, both bodies | `browser.sh get_network_request <p> --reqid <n>` |
| state of the page | `browser.sh evaluate_script '() => location.search' --pageId <p>` |
| why it looks like this | `browser.sh get_css_styles <p> <uid>` |
| how it looks | `browser.sh take_screenshot <p> --filePath orders.png`, then read the file with the Read tool |

## 4. See a value without editing the code

```sh
browser.sh set_logpoints <p> "src/orders.ts:42 'order', order.id, order.customer"
```

Repeat the action, then read the console. The line is the one of the source
file; the answer says what it was bound to. An object prints as
`[object Object]` in the list; `get_console_message` shows it as JSON. The
list given replaces the one before; with no list, all are removed. On the first
load after a rebuild, code that runs during the load is not logged: reload
once more before concluding that the line does not run.

## 5. Make a request fail, or answer something else

| Wanted | Command |
| --- | --- |
| the request never arrives | `browser.sh mock_network <p> --route 'http://localhost:3000/api/orders' --abort` |
| another body, status 200 | `browser.sh save empty.json '[]'`, then `browser.sh mock_network <p> --route '<url>' --body empty.json` |
| an error status | reload with a script that answers for `fetch`, below |
| back to normal | `browser.sh remove_network_mock <p>` |

```sh
browser.sh navigate_page <p> --url <url> --initScript 'const real = window.fetch; window.fetch = (input, init) => String(input.url ?? input).includes("/api/orders") ? Promise.resolve(new Response("{\"error\":\"down\"}", { status: 503 })) : real(input, init)'
```

Reload after a mock for it to apply. The report says that the answer was faked.

## 6. Measure

| Question | Command |
| --- | --- |
| how long the page takes to show | `browser.sh performance_start_trace <p> --reload --autoStop`: LCP, CLS and the insights |
| one insight in detail | `browser.sh performance_analyze_insight <p> <set id> <name>`, both as the trace printed them |
| how long an action takes | `browser.sh performance_start_trace <p> --no-reload --no-autoStop`, the action, `browser.sh performance_stop_trace <p>` |
| accessibility and good practices | `browser.sh lighthouse_audit <p> --mode snapshot` |

A number from a development server is not the one a person gets: say which
server was measured.

## 7. Limits

- An address outside the allowed ones fails as `net::ERR_INTERNET_DISCONNECTED`,
  in the page too: a font or an image from another site fails here and not for a
  person. It is reported under `Open`, not as an error of the app.
- `navigate_page` ends with exit code 0 when the page did not load; read its text.
- `emulate --networkConditions` is refused while addresses are limited, which
  is always except with `--resources`; § 5 makes a request fail instead.
- Masking covers headers, query values, JSON fields and bearer tokens by name.
  A screenshot is not masked.
- `evaluate_script` ends with the value of the function; it waits for a Promise.
