// char-count v0.6.0
// char-count: count source-content grapheme clusters in strings and Typst content.

/// Add the numeric values from two dictionaries, treating missing keys as 0.
#let dictionary-sum(a, b) = {
  let result = (:)
  for key in (a.keys() + b.keys()).dedup() {
    result.insert(key, a.at(key, default: 0) + b.at(key, default: 0))
  }
  result
}

/// Number of characters, including spaces, in one Danish normal page.
#let NORMAL_PAGE_CHARACTERS = 2400

/// Build a statistics dictionary from the two raw cluster counts.
#let make-stats(with-spaces, without-spaces) = (
  characters-with-spaces: with-spaces,
  characters-without-spaces: without-spaces,
  normal-pages: with-spaces / NORMAL_PAGE_CHARACTERS,
)

/// Count grapheme clusters and Danish normal pages in a string.
///
/// Returns character counts with and without whitespace, and normal pages.
/// One normal page is 2,400 characters including spaces.
#let string-char-count(string) = {
  let clusters = string.clusters()
  let whitespace = clusters.filter(cluster => cluster.match(regex("^\\s+$")) != none)
  make-stats(clusters.len(), clusters.len() - whitespace.len())
}

/// Element names ignored by `char-count-of` and `char-count` by default.
#let IGNORED_ELEMENTS = (
  "bibliography",
  "outline",
  "cite",
  "counter-update",
  "equation",
  "h",
  "hide",
  "image",
  "line",
  "figure",
  "metadata",
  "path",
  "polygon",
  "ref",
  "repeat",
  "state-update",
  "v",
)

#let parse-basic-where-selector(selector) = {
  // Typst does not expose a selector's target and fields directly. Limit this
  // representation-based fallback to the simple form we can interpret safely.
  let matched = repr(selector).match(regex("^([\\w]+)\\.where(.*)$"))
  if matched == none {
    panic("Only `element.where(key: value, ..)` selectors are supported.")
  }
  let (element-fn, fields) = matched.captures
  (element-fn: element-fn, fields: eval(fields))
}

#let interpret-exclude-patterns(exclude) = {
  exclude.map(pattern => {
    // Element functions stay functions so `list.item` and `enum.item`, which
    // share the represented name "item", can be told apart.
    if type(pattern) in (str, label, dictionary, function) { pattern }
    else if type(pattern) == selector {
      parse-basic-where-selector(pattern)
    } else {
      panic(
        "Exclude patterns must be element functions, strings, "
          + "selectors, or labels; got:",
        pattern,
      )
    }
  })
}

/// Represented names of elements that start and end their own text segment.
/// Grapheme clusters never join across a segment boundary, so `a` in one table
/// cell and a combining accent in the next still count as two characters.
#let BLOCK_ELEMENTS = (
  "align",
  "block",
  "box",
  "caption",
  "cell",
  "columns",
  "enum",
  "figure",
  "footnote",
  "grid",
  "heading",
  "item",
  "list",
  "pad",
  "par",
  "place",
  "quote",
  "stack",
  "table",
  "terms",
)

/// Build a function that tells whether a content element matches any of the
/// exclude patterns: element functions, element-name strings, labels, or simple
/// `element.where(..)` selectors.
#let make-matcher(patterns) = {
  // Normalize patterns once instead of repeating the work for every node.
  let patterns = interpret-exclude-patterns((patterns,).flatten())
  let selectors = patterns.filter(
    pattern => type(pattern) == dictionary and "element-fn" in pattern,
  )
  let functions = patterns.filter(pattern => type(pattern) == function)
  let names = patterns.filter(pattern => type(pattern) == str)
  let labels = patterns.filter(pattern => type(pattern) == label)

  content => {
    let element-fn = content.func()
    let element-name = repr(element-fn)
    let fields = content.fields()
    // Selectors only carry the represented name, so `table.cell.where(..)`
    // also matches grid cells with the same fields.
    (
      selectors.any(((element-fn: wanted-name, fields: wanted-fields)) => (
        element-name == wanted-name
          and wanted-fields.pairs().all(
            ((key, value)) => key in fields and fields.at(key) == value,
          )
      ))
        or functions.any(excluded => excluded == element-fn)
        or element-name in names
        or content.at("label", default: none) in labels
    )
  }
}

/// The level of a heading as written in the source: an explicit `level`, or
/// `offset + depth` for headings written with `=` syntax.
#let heading-level(fields) = {
  let level = fields.at("level", default: auto)
  if type(level) == int { level }
  else { fields.at("offset", default: 0) + fields.at("depth", default: 1) }
}

/// Traverse content, apply `f` to text-like leaves, and return nested results.
///
/// When `boundary` is not `none`, it is inserted before and after the results
/// of every block-level element listed in `BLOCK_ELEMENTS`, and between a term
/// and its description.
///
/// A heading that matches `exclude-sections` is skipped together with
/// everything after it, up to the next heading of the same or a higher level.
///
/// When `markers` is `true`, every heading puts
/// `(char-count-heading: level, label: label-or-none)` before its results,
/// even when it is excluded, so callers can tell where sections start.
///
/// This is a low-level helper. Most callers should use `char-count-of`.
#let map-tree(
  f,
  content,
  exclude: IGNORED_ELEMENTS,
  exclude-sections: (),
  boundary: none,
  markers: false,
) = {
  if content == none { return none }

  let is-excluded = make-matcher(exclude)
  let starts-section = make-matcher(exclude-sections)
  let figure-body-excluded = "figure-body" in (exclude,).flatten()

  let wrap(result) = {
    if result == none or boundary == none { result }
    else { (boundary, result, boundary) }
  }

  // Returns `(result, skip)`. `skip` is the level of the excluded section we
  // are inside, or `none`. It is threaded through the whole walk in document
  // order, because the rest of a section is often not a sibling of its
  // heading: a `#set` rule wraps everything after it in a `styled` element.
  let map-subtree(content, skip) = {
    if content == none { return (none, skip) }

    let element-name = repr(content.func())
    let fields = content.fields()
    let is-block = element-name in BLOCK_ELEMENTS

    let marker = none
    if element-name == "heading" {
      let level = heading-level(fields)
      if markers {
        marker = (char-count-heading: level, label: content.at("label", default: none))
      }
      // A heading of the same or a higher level ends the excluded section.
      if skip != none and level <= skip { skip = none }
      if skip == none and starts-section(content) {
        return ((marker, boundary).filter(x => x != none), level)
      }
    }

    if is-excluded(content) {
      // An excluded block still separates the text on either side of it.
      let separator = if boundary != none and is-block { boundary }
      return ((marker, separator).filter(x => x != none), skip)
    }

    // Leaves inside an excluded section are dropped. Containers are still
    // walked, so a heading nested inside them can end the section.
    let leaf(text) = if skip == none { f(text) }

    // Map several children in order, carrying `skip` from one to the next.
    // Closures cannot change outer variables, so `skip` goes in and out.
    let map-all(children, skip) = {
      let results = ()
      for child in children {
        let (result, next) = map-subtree(child, skip)
        skip = next
        if result != none { results.push(result) }
      }
      (results, skip)
    }

    let result = if element-name in ("text", "raw") {
      leaf(content.text)
    } else if element-name == "space" {
      leaf(" ")
    } else if element-name == "linebreak" {
      leaf("\n")
    } else if element-name == "parbreak" {
      leaf("\n\n")
    } else if element-name == "pagebreak" {
      leaf("\n\n\n\n")
    } else if element-name == "smartquote" {
      leaf(if content.double { "\"" } else { "'" })
    } else if "children" in fields {
      let (results, next) = map-all(content.children, skip)
      skip = next
      results
    } else if element-name == "figure" {
      let body = if not figure-body-excluded {
        let (result, next) = map-subtree(content.body, skip)
        skip = next
        wrap(result)
      }
      let caption = if "caption" in fields {
        let (result, next) = map-subtree(content.caption, skip)
        skip = next
        result
      }
      (body, caption).filter(result => result != none)
    } else if element-name == "styled" {
      let (result, next) = map-subtree(content.child, skip)
      skip = next
      result
    } else if "term" in fields and "description" in fields {
      let (results, next) = map-all((content.term, content.description), skip)
      skip = next
      results.map(wrap)
    } else if "body" in fields {
      let (result, next) = map-subtree(content.body, skip)
      skip = next
      result
    } else {
      none
    }

    let result = if is-block { wrap(result) } else { result }
    (if marker == none { result } else if result == none { (marker,) } else { (marker, result) }, skip)
  }

  map-subtree(content, none).first()
}

/// Count a content value and the section of each labelled heading in it, in
/// one walk. Takes the same arguments as `char-count-of`.
///
/// Returns `(total: stats, sections: (label-name: stats, ..))`. A section is a
/// heading, its text and its subsections, up to the next heading of the same
/// or a higher level. The same exclusions apply to sections and to the total.
#let section-char-counts(
  content,
  exclude: (),
  exclude-sections: (),
  footnotes: true,
  figures: false,
) = {
  if type(content) == str {
    return (total: string-char-count(content), sections: (:))
  }

  let defaults = if figures {
    IGNORED_ELEMENTS.filter(name => name != "figure")
  } else { IGNORED_ELEMENTS }
  let excluded-elements = (
    defaults + (exclude,).flatten() + if footnotes { () } else { (footnote,) }
  )

  // Join inline text before segmenting so styling cannot split a grapheme
  // cluster, but keep block-level elements in separate segments.
  let boundary = (char-count-boundary: true)
  let pieces = (map-tree(
    x => x,
    content,
    exclude: excluded-elements,
    exclude-sections: exclude-sections,
    boundary: boundary,
    markers: true,
  ),)
    .filter(x => x != none)
    .flatten()

  // Count each segment once, and add it to the total and to every labelled
  // section that is open at that point.
  let empty = string-char-count("")
  let total = empty
  let sections = (:)
  let open = () // (level, label name) of the open labelled sections
  let segment = ""
  for piece in pieces + (boundary,) {
    if type(piece) == str {
      segment += piece
      continue
    }
    if segment != "" {
      let stats = string-char-count(segment)
      total = dictionary-sum(total, stats)
      for (_, key) in open {
        sections.insert(key, dictionary-sum(sections.at(key), stats))
      }
      segment = ""
    }
    if "char-count-heading" in piece {
      let level = piece.char-count-heading
      // A heading closes the open sections of the same or a lower level.
      open = open.filter(((open-level, _)) => open-level < level)
      if piece.label != none {
        let key = str(piece.label)
        if key not in sections { sections.insert(key, empty) }
        if key not in open.map(((_, k)) => k) { open.push((level, key)) }
      }
    }
  }

  let finish(stats) = make-stats(stats.characters-with-spaces, stats.characters-without-spaces)
  (
    total: finish(total),
    sections: sections.pairs().map(((key, stats)) => (key, finish(stats))).to-dict(),
  )
}

/// Count grapheme clusters in a string or content value.
///
/// - `content`: A string or Typst content.
/// - `exclude`: Additional element functions, element-name strings, labels, or
///   simple `element.where(..)` selectors to omit with their descendants.
/// - `exclude-sections`: Patterns like `exclude` that pick headings. Each
///   matching heading is omitted together with its section: everything after
///   it up to the next heading of the same or a higher level.
/// - `footnotes`: Whether footnote text counts. Default: `true`.
/// - `figures`: Whether figure bodies and captions count. Default: `false`.
///
/// Returns character counts with and without whitespace, and normal pages.
/// One normal page is 2,400 characters including spaces.
#let char-count-of(content, ..options) = section-char-counts(content, ..options).total

/// Return the final document-wide statistics dictionary.
///
/// Must be called inside `context`, in a document that uses `#show: char-count`.
/// Use it to calculate with or round the totals, for example
/// `#context calc.round(final-stats().normal-pages, digits: 2)`.
#let final-stats() = {
  let stats = state("charometer").final()
  assert(
    stats != none,
    message: (
      "Global character count is not enabled.\n"
      + "Hint: Please add `#show: char-count` before the document."
    ),
  )
  stats
}

/// Read one field from the final document-wide count.
///
/// Use `char-count` as a show rule before calling this function.
#let global-total(field) = context {
  let stats = final-stats()

  assert(
    field in stats,
    message: (
      "Total " + repr(field)
      + " not found in character count result.\n"
      + "Hint: the counter returned " + repr(stats) + "."
    ),
  )

  stats.at(field)
}

/// The final document-wide number of grapheme clusters, including spaces.
///
/// Requires `#show: char-count` before the document body.
#let total-characters-with-spaces = global-total(
  "characters-with-spaces",
)

/// The final document-wide number of grapheme clusters, excluding whitespace.
///
/// Requires `#show: char-count` before the document body.
#let total-characters-without-spaces = global-total(
  "characters-without-spaces",
)

/// Statistics for each labelled heading's section, keyed by label name.
/// Filled by `char-count` and read with `section-stats`.
#let sections-state = state("char-count-sections")

/// Number of decimals `total-normal-pages` and `total-summary` show.
/// Set it with `#show: char-count.with(digits: ..)`.
#let digits-state = state("char-count-digits", 2)

/// Which count `total-summary` shows as "tegn".
/// Set it with `#show: char-count.with(field: ..)`.
#let field-state = state("char-count-field", "characters-with-spaces")

/// The character fields that can be shown as "tegn".
#let CHARACTER_FIELDS = ("characters-with-spaces", "characters-without-spaces")

#let check-field(field) = assert(
  field in CHARACTER_FIELDS,
  message: "`field` must be \"characters-with-spaces\" or \"characters-without-spaces\".",
)

#let check-digits(digits) = assert(
  type(digits) == int and digits >= 0,
  message: "`digits` must be a non-negative integer.",
)

/// Format a character count as normal pages, rounded half up to `digits`
/// decimals, e.g. `format-normal-pages(6545)` gives `"2.73"`.
///
/// Rounds with integers, since floats like 2412 / 2400 = 1.005 cannot be
/// rounded reliably.
#let format-normal-pages(characters, digits: 2, decimal-separator: ".") = {
  check-digits(digits)
  let scale = calc.pow(10, digits)
  let scaled = characters * scale
  let rounded = calc.quo(scaled, NORMAL_PAGE_CHARACTERS)
  if 2 * calc.rem(scaled, NORMAL_PAGE_CHARACTERS) >= NORMAL_PAGE_CHARACTERS {
    rounded += 1
  }
  let whole = calc.quo(rounded, scale)
  let fraction = str(calc.rem(rounded, scale))
  str(whole) + if digits > 0 {
    decimal-separator + "0" * (digits - fraction.len()) + fraction
  }
}

/// The final document-wide number of Danish normal pages, rounded to the
/// decimals set with `char-count.with(digits: ..)` (default 2).
///
/// One normal page is 2,400 characters including spaces. Requires
/// `#show: char-count` before the document body. For the unrounded number,
/// use `final-stats().normal-pages`.
#let total-normal-pages = context format-normal-pages(
  final-stats().characters-with-spaces,
  digits: digits-state.final(),
)

/// Format statistics the Danish way, e.g. `12.345 tegn · 5,14 normalsider`.
///
/// Normal pages are rounded half up to `digits` decimals for display only.
/// `thousands-separator` goes between digit groups and `separator` between
/// the character count and the normal pages. `field` picks which count is
/// shown as "tegn"; normal pages always use the count with spaces.
#let format-danish(
  stats,
  digits: 2,
  thousands-separator: ".",
  separator: " · ",
  field: "characters-with-spaces",
) = {
  check-digits(digits)
  check-field(field)
  assert(
    type(thousands-separator) == str and type(separator) == str,
    message: "`thousands-separator` and `separator` must be strings.",
  )

  let characters = str(stats.at(field))
  let groups = ()
  while characters.len() > 3 {
    groups.insert(0, characters.slice(-3))
    characters = characters.slice(0, -3)
  }
  groups.insert(0, characters)

  let pages-text = format-normal-pages(
    stats.characters-with-spaces,
    digits: digits,
    decimal-separator: ",",
  )

  groups.join(thousands-separator) + "\u{00A0}tegn" + separator + pages-text + " normalsider"
}

/// The final document-wide count formatted with `format-danish`.
///
/// Uses the decimals and field set with `char-count.with(digits: .., field: ..)`.
/// Requires `#show: char-count` before the document body.
#let total-summary = context format-danish(
  final-stats(),
  digits: digits-state.final(),
  field: field-state.final(),
)

/// A show rule that renders content unchanged and adds its count to the global
/// total. Accepts the same named arguments as `char-count-of`, plus `digits`:
/// how many decimals `total-normal-pages` and `total-summary` show (default 2),
/// and `field`: which count `total-summary` shows as "tegn".
#let char-count(
  content,
  exclude: (),
  exclude-sections: (),
  footnotes: true,
  figures: false,
  digits: 2,
  field: "characters-with-spaces",
) = {
  check-digits(digits)
  check-field(field)
  digits-state.update(digits)
  field-state.update(field)
  let (total: stats, sections: sections) = section-char-counts(
    content,
    exclude: exclude,
    exclude-sections: exclude-sections,
    footnotes: footnotes,
    figures: figures,
  )

  state("charometer").update(old-stats => {
    let totals = if old-stats == none { stats } else { dictionary-sum(old-stats, stats) }
    make-stats(totals.characters-with-spaces, totals.characters-without-spaces)
  })

  // Keep each labelled heading's section for `section-stats`.
  sections-state.update(old => {
    let result = if old == none { (:) } else { old }
    for (key, value) in sections {
      let totals = dictionary-sum(result.at(key, default: (:)), value)
      result.insert(
        key,
        make-stats(totals.characters-with-spaces, totals.characters-without-spaces),
      )
    }
    result
  })

  content
}

/// Return the statistics dictionary for the section under the heading with
/// label `target`: the heading, its text and its subsections, up to the next
/// heading of the same or a higher level.
///
/// Must be called inside `context`, in a document that uses `#show: char-count`.
#let section-stats(target) = {
  assert(
    type(target) == label,
    message: "`section-stats` takes a heading label, like `<intro>`.",
  )
  let sections = sections-state.final()
  assert(
    sections != none,
    message: (
      "Global character count is not enabled.\n"
      + "Hint: Please add `#show: char-count` before the document."
    ),
  )
  assert(
    str(target) in sections,
    message: (
      "No counted heading has the label <" + str(target) + ">.\n"
      + "Hint: label the heading, like `= Indledning <" + str(target) + ">`, "
      + "and put it after `#show: char-count`."
    ),
  )
  sections.at(str(target))
}

/// The section under the heading with label `target`, formatted with
/// `format-danish`, e.g. `1.234 tegn · 0,51 normalsider`.
///
/// Uses the decimals and field set with `char-count.with(digits: .., field: ..)`.
/// Requires `#show: char-count` before the document body.
#let section-summary(target) = context format-danish(
  section-stats(target),
  digits: digits-state.final(),
  field: field-state.final(),
)

/// Show a paragraph with its character count in the left margin.
///
/// `field` picks the count, like in `char-count`. When `max` is set, the
/// number turns red once the count goes over it. The number itself is not
/// added to the document total. Accepts the same `exclude`, `exclude-sections`,
/// `footnotes` and `figures` options as `char-count-of`.
#let count-paragraph(
  body,
  field: "characters-with-spaces",
  max: none,
  exclude: (),
  exclude-sections: (),
  footnotes: true,
  figures: false,
) = {
  check-field(field)
  assert(
    max == none or type(max) == int,
    message: "`max` must be a whole number or `none`.",
  )
  let count = char-count-of(
    body,
    exclude: exclude,
    exclude-sections: exclude-sections,
    footnotes: footnotes,
    figures: figures,
  ).at(field)
  let colour = if max != none and count > max { red } else { gray }

  block(width: 100%, {
    // Inside `context`, so the global `char-count` total skips the number.
    place(left, dx: -3.5em, context box(
      width: 3em,
      align(right, text(0.7em, fill: colour)[#count]),
    ))
    body
  })
}
