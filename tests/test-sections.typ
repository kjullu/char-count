#import "../char-count.typ": *

// Counts characters without spaces, so only the letters matter.
#let count(content, ..args) = char-count-of(content, ..args).characters-without-spaces

#let doc = [
  = Intro
  aaaa

  = Bilag <bilag>
  bbbb
  == Under
  cccc
  === Dybere
  dddd

  = Konklusion
  eeee
]

// Intro(5) aaaa(4) Bilag(5) bbbb(4) Under(5) cccc(4) Dybere(6) dddd(4)
// Konklusion(10) eeee(4)
#assert.eq(count(doc), 51)

// The section runs until the next heading of the same level, subsections included.
#assert.eq(count(doc, exclude-sections: <bilag>), 5 + 4 + 10 + 4)

// Plain `exclude` still only removes the heading text itself.
#assert.eq(count(doc, exclude: <bilag>), 51 - 5)

// A selector excludes every matching section.
#assert.eq(count(doc, exclude-sections: heading.where(depth: 2)), 51 - 5 - 4 - 6 - 4)

// An excluded `==` section ends at the next `=` heading.
#assert.eq(
  count(
    [
      = A
      == Skip <skip>
      xx
      = B
      yy
    ],
    exclude-sections: <skip>,
  ),
  1 + 1 + 2,
)

// A section at the end runs to the end of the content.
#assert.eq(
  count(
    [
      = Keep
      = Bilag <bilag>
      gone
    ],
    exclude-sections: <bilag>,
  ),
  4,
)

// A set rule wraps the rest of the content in `styled`, which must not end the section.
#assert.eq(
  count(
    [
      = Bilag <bilag>
      bbbb
      #set text(red)
      == Under
      cccc
      = Konklusion
      eeee
    ],
    exclude-sections: <bilag>,
  ),
  10 + 4,
)

// Headings with an explicit level work too.
#assert.eq(
  count(
    [
      #heading(level: 1)[A]
      #heading(level: 2)[Skip] <skip>
      xx
      #heading(level: 3)[Deeper]
      yy
      #heading(level: 2)[B]
      zz
    ],
    exclude-sections: <skip>,
  ),
  1 + 1 + 2,
)

// Wrapping a section in a labelled block and using `exclude` still works.
#assert.eq(
  count(
    [
      = Intro
      aaaa
      #[
        = Bilag
        bbbb
      ] <bilag>
    ],
    exclude: <bilag>,
  ),
  9,
)

// `count-paragraph` accepts the option. Its margin number is inside
// `context`, so the outer count only sees the body.
#assert.eq(
  char-count-of(count-paragraph(exclude-sections: <x>)[
    = Gone <x>
    gone
  ]).characters-without-spaces,
  8,
)

// The global show rule skips the section, even after set rules.
#show: char-count.with(exclude-sections: <bilag>)

= Intro
aaaa

#set par(justify: true)

= Bilag <bilag>
bbbb

== Under
cccc

= Konklusion
eeee

#context assert.eq(final-stats().characters-without-spaces, 5 + 4 + 10 + 4)
