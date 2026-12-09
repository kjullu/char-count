# Exclusions

Both counting functions omit non-prose content by default. The `exclude`
argument adds patterns; it does not remove the defaults.

## Default exclusions

The exported `IGNORED_ELEMENTS` array contains these element names:

```text
bibliography, outline, cite, counter-update, equation, h, hide, image,
line, figure, metadata, path, polygon, ref, repeat, state-update, v
```

Because `figure` is excluded, both its body and caption are omitted. Pass `figures: true` to count them. Footnotes are counted by default; pass `footnotes: false` to omit them.

## Element functions

Pass an element function to omit every instance of that element:

```typ
#char-count-of([Keep #emph[omit]], exclude: emph)
#char-count-of([Title #footnote[omit]], exclude: (emph, footnote))
```

A single value and an array are both accepted. Element functions are compared directly, so `exclude: list.item` leaves `enum.item` and `terms.item` alone, and `table.cell` leaves `grid.cell` alone.

## Element-name strings

Strings use Typst's represented element names and are useful when a function
is inconvenient to pass. Some elements share a name. `"item"` matches list, enum, and term items, and `"cell"` matches table and grid cells. Pass the function instead when that matters:

```typ
#char-count-of([Keep #emph[omit]], exclude: "emph")
```

The low-level figure traversal also recognizes the special strings
`"figure-body"` and `"caption"`.

## Labels

A label excludes the labelled element and all descendants:

```typ
#char-count-of([Keep #emph[omit] <private>], exclude: <private>)
```

The whitespace outside the labelled element is still counted.

## Simple `where` selectors

Selectors can match element fields:

```typ
#char-count-of(
  [#heading(level: 1)[Keep] #heading(level: 2)[Omit]],
  exclude: heading.where(level: 2),
)
```

Only selectors represented as `element.where(key: value, ..)` are supported.
Compound selectors, regex selectors, selector combinations, and arbitrary
selector transformations are rejected. This limitation exists because Typst
does not expose selector targets and fields directly. For the same reason, selectors match by represented name, so `table.cell.where(x: 0)` also matches grid cells with `x: 0`, and `list.item.where(..)` also matches enum and term items.

## Excluding a whole section

Typst has no section element. A heading only holds its own title, and the text
under it is a separate element that comes after it. So `exclude` on a heading
removes the title and nothing else:

```typ
= Bilag <bilag>
This text still counts.

#show: char-count.with(exclude: <bilag>)  // only removes "Bilag"
```

To leave out the heading and everything under it, subsections included, use
`exclude-sections`:

```typ
#show: char-count.with(exclude-sections: <bilag>)

= Bilag <bilag>
Not counted.
== Underafsnit
Not counted either.

= Konklusion
Counted again.
```

The section ends at the next heading of the same or a higher level, or at the
end of the counted content. `exclude-sections` takes the same pattern forms as
`exclude`, so `exclude-sections: heading.where(depth: 2)` leaves out every `==`
section. Patterns that match something other than a heading do nothing.

Heading levels are read from the source, like selectors: an explicit `level`,
or the number of `=` plus any `offset`. Levels set with `#set heading(offset: ..)`
are not seen.

Another option is to wrap the section in a content block with a label, and pass
that label to `exclude`:

```typ
#[
= Bilag
...
== Underafsnit
...
] <bilag>
```

## Subtree behavior

An exclusion removes the entire matched subtree. For example, excluding
`emph` removes the emphasized text itself rather than merely ignoring its
styling. Excluding multiple nested elements does not double-subtract content.

Selectors compare only fields explicitly present in the input content. Missing fields never match, even if a set rule or Typst default would supply a value during layout. For headings written with `=` syntax, use `heading.where(depth: 2)` to exclude `==` headings. Use `heading.where(level: 2)` when the heading explicitly supplies `level: 2`. Inherited styles and computed heading levels are not resolved by this traversal.
