# `count-paragraph`

Shows a paragraph as normal, with its character count in small grey text in the left margin. Use it to check how long one paragraph is.

![Three paragraphs with their counts in the margin](count-paragraph.png)

## Example

```typ
#import "char-count.typ": count-paragraph

#count-paragraph[Første afsnit her.]

#count-paragraph(max: 10)[Dette afsnit er for langt.]
```

The first paragraph gets `18` in the margin. The second gets a red `26`, since it is over the limit of 10.

Remove the `count-paragraph` wrapper again when you no longer need the number.

## Signature

```typ
count-paragraph(body, field: "characters-with-spaces", max: none, exclude: (), exclude-sections: (), footnotes: true, figures: false) -> content
```

## Parameters

### `body`

`content` — required, positional

The paragraph to show and count.

### `field`

`str` — optional, named — default: `"characters-with-spaces"`

Which count to show. Use `"characters-without-spaces"` to leave out spaces:

```typ
#count-paragraph(field: "characters-without-spaces")[Uden mellemrum.] // 14
```

### `max`

`int` or `none` — optional, named — default: `none`

When set, the number turns red once the count is over `max`. With the default `none` the number stays grey.

### `exclude`, `exclude-sections`, `footnotes` and `figures`

Same as in [`char-count-of`](char-count-of.md#exclude).

## With the document total

The number in the margin is not added to the [`char-count`](char-count.md) total, so the paragraph is counted once, the same as without the wrapper.
