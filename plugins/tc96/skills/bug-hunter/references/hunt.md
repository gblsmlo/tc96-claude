---
description: The cases to try when looking for unknown bugs, by kind of surface - any input, a screen, a form, an endpoint, a write, a list, dates and money.
---

# Hunt: what to try

Pick the rows that apply to the feature and that its tests do not cover. Read
the code for each row first; run the ones the code does not clearly handle.

## Contents

1. Any input
2. A screen
3. A form or a write from the screen
4. An endpoint
5. A write in the store
6. Lists, dates and money

## 1. Any input

- missing, `null`, empty text, only spaces, an empty list;
- zero, negative, a decimal, one more than the limit;
- a number that arrives as text;
- very long text, an accent, an emoji, a quote, `<b>`;
- the same thing twice.

## 2. A screen

- no records, one record, more than a page;
- a record with every optional field missing;
- the request fails, or answers 200 with an empty body;
- the response of an earlier request arrives after a later one;
- reload in the middle, back button, a link opened directly;
- another record opened without leaving the screen;
- a phone width; only the keyboard.

## 3. A form or a write from the screen

- double click on the button;
- the server refuses: is the reason shown, and is what was typed kept;
- the server fails: does the screen still say it worked;
- after saving, does the list show the new value without a reload;
- leave with unsaved changes.

## 4. An endpoint

- no session; another person's record by its ID;
- an ID that does not exist, or is malformed;
- an unknown field, a missing one, a wrong type;
- the same request sent twice;
- does an error answer with the right status, and without internal details.

## 5. A write in the store

- two writes of the same record at once;
- the second of two steps fails: what is left of the first;
- a value read before the write and stale at the write;
- a record deleted between the read and the write.

## 6. Lists, dates and money

- the first and the last item; the last page; a filter that matches nothing;
- two items equal in the sorted field: is the order stable across pages;
- the end of a month, 29 February, midnight, a person in another time zone;
- the sum of rounded values against the rounded sum; cents as decimals.
