# API reference

This page documents every value exported by `char-count.typ`. Most users only
need the entries in the high-level API section.

## High-level API

### `char-count-of(content, exclude: (), exclude-sections: (), footnotes: true, figures: false)`

Immediately counts a string or content value and returns a statistics
dictionary. See the [full guide](char-count-of.md).

### `count-paragraph(body, field: "characters-with-spaces", max: none, exclude: (), exclude-sections: (), footnotes: true, figures: false)`

Shows `body` with its character count in the left margin. The number turns red when `max` is set and the count is over it. The number is not added to the `char-count` total. See the [full guide](count-paragraph.md).

### `char-count(content, exclude: (), exclude-sections: (), footnotes: true, figures: false, digits: 2, field: "characters-with-spaces")`

Show-rule function that returns content unchanged and accumulates its count in
document state. `field` picks which count `total-summary` shows. See the [full guide](char-count.md).

### `total-characters-with-spaces`

Contextual content containing the final document-wide count. It requires the
`char-count` show rule.

### `total-normal-pages`

Contextual content containing the final document-wide normal-page count,
rounded half up to the `digits` set on `char-count` (default 2). One
normal page is 2,400 characters including spaces. It requires the `char-count`
show rule.

### `total-characters-without-spaces`

Contextual content containing the final document-wide count with whitespace left out. It requires the `char-count` show rule.

### `total-summary`

Contextual content showing the final total with `format-danish`, for example `12.345 tegn · 5,14 normalsider`, with the `digits` and `field` set on `char-count`. It requires the `char-count` show rule.

### `final-stats()`

Returns the final statistics dictionary as numbers. Call it inside `context`. It fails with a hint if `char-count` is not enabled.

### `section-stats(target)`

Returns the statistics dictionary for the section under the heading labelled
`target`: the heading, its text and its subsections, up to the next heading of
the same or a higher level. Call it inside `context`. It fails with a hint if
`char-count` is not enabled or no counted heading has that label. See
[Counting one section](char-count.md#counting-one-section).

### `section-summary(target)`

Contextual content showing `section-stats(target)` with `format-danish`, using
the `digits` and `field` set on `char-count`.

### `format-danish(stats, digits: 2, thousands-separator: ".", separator: " · ", field: "characters-with-spaces")`

Formats a statistics dictionary as `12.345 tegn · 5,14 normalsider`. `field` picks which count is shown as "tegn". Normal pages are rounded half up to `digits` decimals for display only. `digits` must be 0 or more. The rounding uses the character count, so `normal-pages` in the dictionary is ignored.

### `format-normal-pages(characters, digits: 2, decimal-separator: ".")`

Formats a character count as normal pages, rounded half up to `digits` decimals, for example `format-normal-pages(6545)` gives `"2.73"`.

## Configuration

### `IGNORED_ELEMENTS`

An array of represented element-name strings used as the default exclusion
list. The high-level functions always include these defaults. See
[Exclusions](exclusions.md#default-exclusions).

### `BLOCK_ELEMENTS`

Represented element names that `char-count-of` counts as separate pieces, so grapheme clusters never join across them.

### `CHARACTER_FIELDS`

The counts `field` accepts: `"characters-with-spaces"` and `"characters-without-spaces"`.

### `NORMAL_PAGE_CHARACTERS`

The number of characters including spaces in one Danish normal page. Its value
is `2400`.

## Low-level helpers

These values are exported for advanced composition and testing. Their shapes
may expose implementation details, so prefer the high-level API when possible.

### `string-char-count(string)`

Counts `string.clusters()` and returns a statistics dictionary with `characters-with-spaces`, `characters-without-spaces`, and `normal-pages`.

### `make-stats(with-spaces, without-spaces)`

Builds a statistics dictionary from two cluster counts and calculates `normal-pages`.

### `dictionary-sum(a, b)`

Returns a new dictionary containing the union of both dictionaries' keys.
Values with the same key are added; a missing key is treated as zero. Values
are expected to support addition.

### `section-char-counts(content, exclude: (), exclude-sections: (), footnotes: true, figures: false)`

Counts `content` like `char-count-of` and also counts the section of every
labelled heading, in one walk. Returns `(total: stats, sections: (name: stats, ..))`,
where `name` is the label's name as a string.

### `map-tree(f, content, exclude: IGNORED_ELEMENTS, exclude-sections: (), boundary: none, markers: false)`

Recursively traverses a content tree and calls `f` for text-like leaf strings.
It returns nested arrays and callback results, with ignored branches removed as
`none`. Unlike `char-count-of`, its `exclude` argument replaces the default
rather than extending it.

The callback receives strings for text, raw text, represented whitespace, and
smart quotes. Callers are responsible for flattening and reducing the nested
result. When `boundary` is not `none`, that value is placed before and after the results of each element in `BLOCK_ELEMENTS`. When `markers` is `true`, each heading puts
`(char-count-heading: level, label: label-or-none)` before its results, even when
it is excluded. A heading that matches `exclude-sections` is dropped with everything after it, up to the next heading of the same or a higher level.

### `make-matcher(patterns)`

Returns a function that takes a content element and tells whether it matches
any of the exclude patterns.

### `heading-level(fields)`

Returns a heading's level from its fields: an explicit `level`, or
`offset + depth` for headings written with `=`.

### `global-total(field)`

Returns contextual content that reads `field` from the final statistics stored
by `char-count`. It asserts that counting was enabled and that the field
exists.

## Internal selector helpers

### `parse-basic-where-selector(selector)`

Converts the represented form of a simple `element.where(..)` selector into a
dictionary with `element-fn` and `fields` entries. Other selector shapes panic.

### `interpret-exclude-patterns(exclude)`

Normalizes an array of exclusion patterns. Strings, labels, and dictionaries
pass through; element functions stay functions; supported selectors
are parsed with `parse-basic-where-selector`. Unsupported types panic.
