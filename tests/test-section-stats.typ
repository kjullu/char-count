#import "../char-count.typ": *


#let doc = [
  = Intro
  aaaa

  = Metode <metode>
  bbbb
  == Under
  cccc
  === Dybere <dybere>
  dddd

  = Konklusion
  eeee
]

#assert.eq(char-count-of(doc).characters-without-spaces, 52)

// Characters without spaces in the section under `target`.
#let section(content, target, ..args) = (
  section-char-counts(content, ..args).sections.at(str(target)).characters-without-spaces
)

// A section is the heading, its text and its subsections.
#assert.eq(section(doc, <metode>), 6 + 4 + 5 + 4 + 6 + 4)
#assert.eq(section(doc, <dybere>), 6 + 4)

// The total is the same as `char-count-of`.
#assert.eq(section-char-counts(doc).total, char-count-of(doc))

// Only labelled headings get a section.
#assert.eq(section-char-counts(doc).sections.keys().sorted(), ("dybere", "metode"))

// Excluded sections inside a section are still left out.
#assert.eq(section(doc, <metode>, exclude-sections: <dybere>), 6 + 4 + 5 + 4)
#assert.eq(section(doc, <dybere>, exclude-sections: <dybere>), 0)

// `exclude: heading` drops the titles but keeps the sections.
#assert.eq(section(doc, <metode>, exclude: heading), 4 + 4 + 4)

// A set rule must not end the section, and the next `=` heading does.
#assert.eq(
  section(
    [
      = A <a>
      aa
      #set text(red)
      == B
      bb
      = C
      cc
    ],
    <a>,
  ),
  1 + 2 + 1 + 2,
)

// Headings with an explicit level work too.
#assert.eq(
  section(
    [
      #heading(level: 2)[A] <a>
      aa
      #heading(level: 3)[B]
      bb
      #heading(level: 2)[C]
      cc
    ],
    <a>,
  ),
  1 + 2 + 1 + 2,
)

// The show rule records every labelled heading's section.
#show: char-count.with(exclude: footnote)

= Intro
aaaa

= Metode <metode>
#section-summary(<metode>)

bbbb#footnote[not counted]

#set par(justify: true)

== Under <under>
cccc

= Konklusion <konklusion>
eeee

#context {
  assert.eq(section-stats(<metode>).characters-without-spaces, 6 + 4 + 5 + 4)
  assert.eq(section-stats(<under>).characters-without-spaces, 5 + 4)
  assert.eq(section-stats(<konklusion>).characters-without-spaces, 10 + 4)
  // The section summary is in `context`, so it is not counted.
  assert.eq(final-stats().characters-without-spaces, 5 + 4 + 6 + 4 + 5 + 4 + 10 + 4)
  assert.eq(type(section-stats(<metode>).normal-pages), float)
}
