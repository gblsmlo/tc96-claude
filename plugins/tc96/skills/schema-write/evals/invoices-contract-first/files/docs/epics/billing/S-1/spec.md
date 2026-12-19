# S-1 Rename and list invoices

Status: ready · Capability: invoices

## Story

As an accountant, I rename a draft or issued invoice and browse my invoices
page by page, so the list says what each invoice is for.

## Acceptance criteria

- AC-1 Given my invoices, when I open the list, then I see 20 per page,
  newest first, and can filter by status (draft, issued, paid, cancelled).
- AC-2 Given an invoice I own, when I rename it to a title of 1 to 120
  characters (spaces around it are ignored), then the new title shows.
- AC-3 Given someone else renamed the invoice after I opened it, when I
  save, then I am told it changed and nothing is overwritten.
- AC-4 Given a cancelled invoice, when I rename it, then I am refused.
- AC-5 Given an invoice I do not own, when I rename it, then I am refused
  without learning whether it exists.
- AC-6 Given a rename that failed on the network, when the app retries,
  then the invoice is renamed once.

## Data

An invoice has an id (positive integer), a title, a status, the date it
was issued (none while draft), its owner and a version that grows on every
change. The table does not exist yet: S-1's persistence task creates it.

## Open questions

None.
