#import "../char-count.typ": char-count, digits-state, final-stats, format-normal-pages, total-normal-pages, total-summary

#show: char-count.with(digits: 3)

Normal pages: #total-normal-pages

Summary: #total-summary

// The setting reaches the totals, and the raw number stays unrounded.
#context assert(digits-state.final() == 3)
#context assert(
  final-stats().normal-pages == final-stats().characters-with-spaces / 2400,
)
#context assert(
  format-normal-pages(final-stats().characters-with-spaces, digits: 3).len() == 5,
)
