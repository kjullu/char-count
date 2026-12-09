# char-count documentation

`char-count` counts Unicode grapheme clusters: the user-perceived characters
returned by Typst's `str.clusters()`. A combining sequence such as `á` and a
joined family emoji each count as one character.

## Main functions

| Function | Use it for |
| --- | --- |
| [`char-count-of`](char-count-of.md) | Count one string or content value immediately. |
| [`count-paragraph`](count-paragraph.md) | Show one paragraph with its count in the margin. |
| [`char-count`](char-count.md) | Accumulate a count across a complete document. |
| [`total-characters-with-spaces`](char-count.md#reading-the-total) | Display the final document-wide character total. |
| [`total-normal-pages`](char-count.md#reading-the-total) | Display the final document-wide normal-page total. |
| [`total-summary`](char-count.md#reading-the-total) | Display the total as `12.345 tegn · 5,14 normalsider`. |
| [`final-stats`](char-count.md#reading-the-total) | Get the final totals as numbers inside `context`. |
| [`section-summary`](char-count.md#counting-one-section) | Display the count of one labelled section. |
| [`section-stats`](char-count.md#counting-one-section) | Get one section's count as numbers inside `context`. |

For most one-off counts, use `char-count-of`. Use `char-count` as a show rule
when the total must include the document body.

## Basic usage

```typ
#import "char-count.typ": char-count-of

#let stats = char-count-of([Hello *world*!])
There are #stats.at("characters-with-spaces") characters.
```

The result is a dictionary so more statistics can be added without changing
the calling convention. It provides these fields:

| Field | Type | Meaning |
| --- | --- | --- |
| `characters-with-spaces` | `int` | Grapheme clusters, including represented whitespace. |
| `characters-without-spaces` | `int` | Grapheme clusters that are not whitespace. |
| `normal-pages` | `float` | Danish normal pages of 2,400 characters including spaces. |

See [Exclusions](exclusions.md) for the default ignored elements and ways to
omit additional content. [The API reference](api-reference.md) documents every
exported value, including low-level traversal helpers.
