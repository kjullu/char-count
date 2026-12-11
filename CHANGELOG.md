# Changelog

## 0.7.0

- Added `section-summary(<label>)`, which shows the characters and normal pages for one section: a labelled heading and everything under it, subsections included, for example `#section-summary(<analyse>)` shows `3.456 tegn · 1,44 normalsider`. The section ends at the next heading of the same or a higher level. It uses the `digits`, `field` and exclusions set on `char-count`, and the summary itself is not counted.
- Added `section-stats(<label>)`, which returns the same numbers as a dictionary inside `context`, like `final-stats`. A label that no counted heading has fails with a hint.
- Added the low-level `section-char-counts`, which returns the total and every labelled section's count from one walk, and a `markers` option to `map-tree` that marks where each heading starts.
- `char-count` counts the total and all sections in one walk, so labelled sections do not slow down compiling.

## 0.6.0

- Added an `exclude-sections` option to `char-count`, `char-count-of` and `count-paragraph` that leaves out a heading together with its whole section, subsections included, for example `#show: char-count.with(exclude-sections: <bilag>)`. The section ends at the next heading of the same or a higher level. Plain `exclude` on a heading still only removes the heading text.
- Documented why `exclude` on a heading does not remove the text under it, and the labelled-block workaround `#[ ... ] <bilag>`.

## 0.5.0

- Added `count-paragraph`, which shows a paragraph with its character count in the left margin, for example `#count-paragraph[...]`. Set `max: 500` to turn the number red when the paragraph is over 500 characters. The number is not added to the document total.
- Added a `field` option to `char-count` and `format-danish` that picks which count `total-summary` shows as "tegn", for example `#show: char-count.with(field: "characters-without-spaces")`. Normal pages still use the count with spaces.

## 0.4.0

- **Breaking**: `total-normal-pages` is now rounded half up to 2 decimals, so a 6,545-character document shows `2.73` instead of `2.7270833333333333`. Use `final-stats().normal-pages` inside `context` for the exact number.
- Added a `digits` option to `char-count` that sets how many decimals `total-normal-pages` and `total-summary` show, for example `#show: char-count.with(digits: 1)` shows `2.7`. The default is 2. Values that are not a whole number of 0 or more fail with "`digits` must be a non-negative integer".
- Added `format-normal-pages(characters, digits: 2, decimal-separator: ".")`, which formats a character count as rounded normal pages. `format-danish` now uses it, so the rounding is the same everywhere.
- Added regression checks for `format-normal-pages` and for `digits` reaching the document totals.

## 0.3.0

- **Breaking**: `format-danish` and `total-summary` now write thousands with a dot, like `12.345 tegn`, instead of a space.
- Added `thousands-separator` and `separator` options to `format-danish`.
- The number and "tegn" now stay on the same line, joined by a no-break space.
- `total-summary` no longer gets an odd gap inside the number in justified text (#2).

## 0.2.0

- Added Danish normal pages, using 2,400 characters including spaces per page.
- Added `characters-without-spaces`, `total-characters-without-spaces`, `final-stats`, `format-danish`, and `total-summary`.
- Added `footnotes` and `figures` options to `char-count-of` and `char-count`.
- Excluding an element function no longer removes other elements with the same name, like `enum.item` when excluding `list.item`.
- Table cells, list items, and other blocks are kept apart when counting grapheme clusters, also when they are excluded.
- Grapheme clusters are counted across inline formatting boundaries.
- Both terms and descriptions in term lists are counted.
- Exclusion selectors no longer match against missing fields.
- Normal pages are calculated from the accumulated character count.
- Element names from older Typst versions were dropped from `IGNORED_ELEMENTS`.
- Rewrote the README and documented the source-content counting limits and counting inside context expressions.

## 0.1.0

- Initial packaged release.
- Count Unicode grapheme clusters in strings and Typst content.
- Accumulate a document-wide count through a show rule.
- Exclude elements by function, name, label, or a simple `where` selector.
