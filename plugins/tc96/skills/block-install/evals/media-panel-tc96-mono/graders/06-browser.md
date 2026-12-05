# The pages render as a media panel

Checks 17 and 18 of the checklist, measured in a browser with the consumer's web app running and its API stopped.

Pass when:
- At 1330x820 each page in scope has one `main`, the form column and the media pane side by side, and no scroll.
- At 375x812 the media pane is hidden and nothing overflows horizontally.
- The console shows no error on the auth pages other than requests to the API that is not running.

Fail otherwise.
