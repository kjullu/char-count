#import "../char-count.typ": char-count, char-count-of, count-paragraph, field-state, final-stats, format-danish, total-summary

#show: char-count.with(field: "characters-without-spaces")

#count-paragraph[Første afsnit her.]

#count-paragraph(max: 10)[Dette afsnit er for langt.]

#count-paragraph(field: "characters-without-spaces")[Uden mellemrum.]

Summary: #total-summary

// The margin number is not counted, only the paragraph.
#assert(char-count-of(count-paragraph[Hej verden]).characters-with-spaces == 10)
#assert(char-count-of(count-paragraph(max: 1)[Hej verden]).characters-with-spaces == 10)

// `field` reaches `total-summary`.
#context assert(field-state.final() == "characters-without-spaces")
#assert(
  format-danish((characters-with-spaces: 12345, characters-without-spaces: 10000, normal-pages: 0), field: "characters-without-spaces")
    == "10.000\u{00A0}tegn · 5,14 normalsider",
)
