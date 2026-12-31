///|
/// moonbit-data-clean: a small CSV/JSON data-cleaning library.
///
/// Features:
/// - Parse CSV text (quoted fields, escaped quotes, CRLF) into rows.
/// - Trim whitespace, drop fully-empty rows, fill empty cells, de-duplicate rows.
/// - Convert cleaned rows to JSON (first row as header) or back to CSV.
///
/// AI assistance disclosure: this code was drafted with AI assistance;
/// design choices and quality responsibility rest with the project author.

///|
/// Parse CSV text into rows of fields.
///
/// Supports double-quoted fields containing commas and newlines,
/// and `""` as an escaped quote inside a quoted field.
/// Spaces or tabs before an opening quote are ignored, so messy
/// exports like `Alice, "hi, there"` still parse as two fields.
/// A leading UTF-8 BOM (common in spreadsheet exports) is skipped.
/// Empty input returns an empty array.
pub fn parse_csv(text : String) -> Array[Array[String]] {
  let chars = text.to_array()
  let rows : Array[Array[String]] = []
  let mut row : Array[String] = []
  let field = StringBuilder()
  let mut field_len = 0
  let mut in_quotes = false
  let mut at_field_start = true
  let mut field_all_space = true
  let mut pending = false
  let mut i = 0
  if chars.length() > 0 && chars[0] == '\u{FEFF}' {
    i = 1
  }
  while i < chars.length() {
    let c = chars[i]
    if in_quotes {
      if c == '"' {
        if i + 1 < chars.length() && chars[i + 1] == '"' {
          field.write_char('"')
          field_len = field_len + 1
          i = i + 2
        } else {
          in_quotes = false
          i = i + 1
        }
      } else {
        field.write_char(c)
        field_len = field_len + 1
        i = i + 1
      }
      pending = true
    } else if c == '"' && (at_field_start || field_all_space) {
      // Opening quote; drop any spaces/tabs written before it.
      field.reset()
      field_len = 0
      in_quotes = true
      at_field_start = false
      field_all_space = false
      pending = true
      i = i + 1
    } else if c == ',' {
      row.push(field.to_string())
      field.reset()
      field_len = 0
      at_field_start = true
      field_all_space = true
      pending = true
      i = i + 1
    } else if c == '\n' {
      row.push(field.to_string())
      field.reset()
      field_len = 0
      rows.push(row)
      row = []
      at_field_start = true
      field_all_space = true
      pending = false
      i = i + 1
    } else if c == '\r' {
      // Part of CRLF, or a lone CR line ending.
      if i + 1 >= chars.length() || chars[i + 1] != '\n' {
        row.push(field.to_string())
        field.reset()
        field_len = 0
        rows.push(row)
        row = []
        at_field_start = true
        field_all_space = true
        pending = false
      }
      i = i + 1
    } else {
      field.write_char(c)
      field_len = field_len + 1
      at_field_start = false
      if c != ' ' && c != '\t' {
        field_all_space = false
      }
      pending = true
      i = i + 1
    }
  }
  if pending || row.length() > 0 || field_len > 0 {
    row.push(field.to_string())
    rows.push(row)
  }
  rows
}

///|
/// Trim leading and trailing spaces, tabs and line breaks from a string.
pub fn trim_string(s : String) -> String {
  let chars = s.to_array()
  let mut lo = 0
  let mut hi = chars.length()
  while lo < hi && is_space(chars[lo]) {
    lo = lo + 1
  }
  while hi > lo && is_space(chars[hi - 1]) {
    hi = hi - 1
  }
  let out = StringBuilder()
  let mut i = lo
  while i < hi {
    out.write_char(chars[i])
    i = i + 1
  }
  out.to_string()
}

///|
fn is_space(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\r' || c == '\n'
}

///|
/// Trim every field of every row.
pub fn trim_rows(rows : Array[Array[String]]) -> Array[Array[String]] {
  let out : Array[Array[String]] = []
  for row in rows {
    let cleaned : Array[String] = []
    for field in row {
      cleaned.push(trim_string(field))
    }
    out.push(cleaned)
  }
  out
}

///|
/// Whether a row has no non-empty field (after trimming).
pub fn is_empty_row(row : Array[String]) -> Bool {
  for field in row {
    if trim_string(field) != "" {
      return false
    }
  }
  true
}

///|
/// Drop rows that are entirely empty.
pub fn drop_empty_rows(rows : Array[Array[String]]) -> Array[Array[String]] {
  let out : Array[Array[String]] = []
  for row in rows {
    if !is_empty_row(row) {
      out.push(row)
    }
  }
  out
}

///|
/// Replace every empty (or whitespace-only) cell with `fill`.
pub fn fill_empty(
  rows : Array[Array[String]],
  fill : String,
) -> Array[Array[String]] {
  let out : Array[Array[String]] = []
  for row in rows {
    let filled : Array[String] = []
    for field in row {
      if trim_string(field) == "" {
        filled.push(fill)
      } else {
        filled.push(field)
      }
    }
    out.push(filled)
  }
  out
}

///|
fn rows_equal(a : Array[String], b : Array[String]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  let mut i = 0
  while i < a.length() {
    if a[i] != b[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
/// Remove duplicate rows, keeping the first occurrence and original order.
pub fn dedupe_rows(rows : Array[Array[String]]) -> Array[Array[String]] {
  let out : Array[Array[String]] = []
  for row in rows {
    let mut seen = false
    for kept in out {
      if rows_equal(kept, row) {
        seen = true
      }
    }
    if !seen {
      out.push(row)
    }
  }
  out
}

///|
/// Full cleaning pipeline: trim fields, drop empty rows,
/// fill empty cells with `fill`, then de-duplicate rows.
pub fn clean_rows(
  rows : Array[Array[String]],
  fill : String,
) -> Array[Array[String]] {
  dedupe_rows(fill_empty(drop_empty_rows(trim_rows(rows)), fill))
}

///|
/// Parse CSV text and run the full cleaning pipeline on it.
pub fn clean_csv(text : String, fill : String) -> Array[Array[String]] {
  clean_rows(parse_csv(text), fill)
}

///|
fn hex_digit(n : Int32) -> Char {
  let digits : Array[Char] = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f',
  ]
  digits[n]
}

///|
/// Escape a string for use inside a JSON string literal.
/// Quotes, backslashes and the usual whitespace escapes are handled,
/// and any other control character below U+0020 becomes a \u00XX escape,
/// so the output stays valid JSON even for messy cell contents.
pub fn json_escape(s : String) -> String {
  let out = StringBuilder()
  for c in s {
    let code = c.to_int()
    if c == '"' {
      out.write_string("\\\"")
    } else if c == '\\' {
      out.write_string("\\\\")
    } else if c == '\n' {
      out.write_string("\\n")
    } else if c == '\r' {
      out.write_string("\\r")
    } else if c == '\t' {
      out.write_string("\\t")
    } else if code == 8 {
      out.write_string("\\b")
    } else if code == 12 {
      out.write_string("\\f")
    } else if code < 32 {
      out.write_string("\\u00")
      out.write_char(hex_digit(code / 16))
      out.write_char(hex_digit(code % 16))
    } else {
      out.write_char(c)
    }
  }
  out.to_string()
}

///|
/// Convert rows to a JSON array of objects, using the first row as keys.
/// Rows shorter than the header get empty strings for missing cells;
/// extra cells beyond the header are ignored.
/// Empty input, or a header with no data rows, returns "[]".
pub fn rows_to_json(rows : Array[Array[String]]) -> String {
  if rows.length() <= 1 {
    return "[]"
  }
  let header = rows[0]
  let out = StringBuilder()
  out.write_string("[")
  let mut r = 1
  while r < rows.length() {
    if r > 1 {
      out.write_string(",")
    }
    out.write_string("{")
    let mut c = 0
    while c < header.length() {
      if c > 0 {
        out.write_string(",")
      }
      let value = if c < rows[r].length() { rows[r][c] } else { "" }
      out.write_string("\"")
      out.write_string(json_escape(header[c]))
      out.write_string("\":\"")
      out.write_string(json_escape(value))
      out.write_string("\"")
      c = c + 1
    }
    out.write_string("}")
    r = r + 1
  }
  out.write_string("]")
  out.to_string()
}

///|
/// Clean CSV text and convert the result to JSON in one step.
pub fn csv_to_json(text : String, fill : String) -> String {
  rows_to_json(clean_csv(text, fill))
}

///|
fn csv_escape_field(field : String) -> String {
  let mut needs_quotes = false
  for c in field {
    if c == ',' || c == '"' || c == '\n' || c == '\r' {
      needs_quotes = true
    }
  }
  if !needs_quotes {
    return field
  }
  let out = StringBuilder()
  out.write_char('"')
  for c in field {
    if c == '"' {
      out.write_string("\"\"")
    } else {
      out.write_char(c)
    }
  }
  out.write_char('"')
  out.to_string()
}

///|
/// Serialize rows back to CSV text (LF line endings, trailing newline).
pub fn rows_to_csv(rows : Array[Array[String]]) -> String {
  let out = StringBuilder()
  for row in rows {
    let mut first = true
    for field in row {
      if !first {
        out.write_char(',')
      }
      first = false
      out.write_string(csv_escape_field(field))
    }
    out.write_char('\n')
  }
  out.to_string()
}

///|
/// Whether a cell is a common "missing value" marker written by
/// spreadsheets and exports: empty, NULL/null, N/A, NA, none or "-".
/// Matching ignores surrounding whitespace and ASCII letter case.
pub fn is_null_marker(field : String) -> Bool {
  let v = lower_ascii(trim_string(field))
  v == "" || v == "null" || v == "n/a" || v == "na" || v == "none" || v == "-"
}

///|
fn lower_ascii(s : String) -> String {
  let out = StringBuilder()
  for c in s {
    let code = c.to_int()
    if code >= 65 && code <= 90 {
      out.write_char(Int32::unsafe_to_char(code + 32))
    } else {
      out.write_char(c)
    }
  }
  out.to_string()
}

///|
/// Replace empty cells and common null markers (see `is_null_marker`)
/// with `fill`. Other cells are kept as they are.
pub fn fill_null_markers(
  rows : Array[Array[String]],
  fill : String,
) -> Array[Array[String]] {
  let out : Array[Array[String]] = []
  for row in rows {
    let filled : Array[String] = []
    for field in row {
      if is_null_marker(field) {
        filled.push(fill)
      } else {
        filled.push(field)
      }
    }
    out.push(filled)
  }
  out
}

///|
/// Pad every row with `fill` up to the widest row's width, so ragged
/// input becomes a rectangle. Longer rows are never truncated.
pub fn normalize_width(
  rows : Array[Array[String]],
  fill : String,
) -> Array[Array[String]] {
  let mut width = 0
  for row in rows {
    if row.length() > width {
      width = row.length()
    }
  }
  let out : Array[Array[String]] = []
  for row in rows {
    let padded : Array[String] = []
    for field in row {
      padded.push(field)
    }
    while padded.length() < width {
      padded.push(fill)
    }
    out.push(padded)
  }
  out
}

///|
fn normalize_header_name(name : String) -> String {
  let out = StringBuilder()
  for c in trim_string(name) {
    let code = c.to_int()
    if code >= 65 && code <= 90 {
      out.write_char(Int32::unsafe_to_char(code + 32))
    } else if c == ' ' || c == '-' || c == '\t' {
      out.write_char('_')
    } else {
      out.write_char(c)
    }
  }
  let normalized = out.to_string()
  if normalized == "" {
    "column"
  } else {
    normalized
  }
}

///|
/// Normalize the header row for use as JSON keys: trim, lower-case ASCII,
/// turn spaces and hyphens into underscores, name empty headers "column",
/// and make duplicates unique with _2, _3, ... suffixes.
/// Data rows are returned unchanged. Empty input stays empty.
pub fn normalize_headers(rows : Array[Array[String]]) -> Array[Array[String]] {
  if rows.length() == 0 {
    return rows
  }
  let header : Array[String] = []
  for name in rows[0] {
    let base = normalize_header_name(name)
    let mut candidate = base
    let mut suffix = 2
    let mut taken = true
    while taken {
      taken = false
      for kept in header {
        if kept == candidate {
          taken = true
        }
      }
      if taken {
        candidate = base + "_" + suffix.to_string()
        suffix = suffix + 1
      }
    }
    header.push(candidate)
  }
  let out : Array[Array[String]] = [header]
  let mut i = 1
  while i < rows.length() {
    out.push(rows[i])
    i = i + 1
  }
  out
}

///|
/// Remove later rows whose cell in `column` repeats an earlier row's,
/// keeping the first occurrence. The header row (first row) is always
/// kept and does not count as a key. Rows too short to have the column
/// share the empty key. An out-of-range column returns rows unchanged.
pub fn dedupe_by_column(
  rows : Array[Array[String]],
  column : Int32,
) -> Array[Array[String]] {
  if rows.length() == 0 || column < 0 {
    return rows
  }
  let mut widest = 0
  for row in rows {
    if row.length() > widest {
      widest = row.length()
    }
  }
  if column >= widest {
    return rows
  }
  let out : Array[Array[String]] = [rows[0]]
  let seen : Array[String] = []
  let mut i = 1
  while i < rows.length() {
    let key = if column < rows[i].length() { rows[i][column] } else { "" }
    let mut duplicate = false
    for kept in seen {
      if kept == key {
        duplicate = true
      }
    }
    if !duplicate {
      seen.push(key)
      out.push(rows[i])
    }
    i = i + 1
  }
  out
}

///|
/// Extended cleaning pipeline: trim, drop empty rows, pad ragged rows,
/// fill empty cells and null markers, de-duplicate, and normalize the
/// header row into stable JSON-friendly keys.
pub fn clean_rows_full(
  rows : Array[Array[String]],
  fill : String,
) -> Array[Array[String]] {
  let trimmed = drop_empty_rows(trim_rows(rows))
  let padded = normalize_width(trimmed, fill)
  let filled = fill_null_markers(padded, fill)
  normalize_headers(dedupe_rows(filled))
}

///|
/// Parse CSV text and run the extended cleaning pipeline on it.
pub fn clean_csv_full(text : String, fill : String) -> Array[Array[String]] {
  clean_rows_full(parse_csv(text), fill)
}

///|
/// Like `rows_to_json`, but pretty-printed with two-space indentation,
/// which is nicer for demos, diffs and hand inspection.
pub fn rows_to_json_pretty(rows : Array[Array[String]]) -> String {
  if rows.length() <= 1 {
    return "[]"
  }
  let header = rows[0]
  let out = StringBuilder()
  out.write_string("[\n")
  let mut r = 1
  while r < rows.length() {
    out.write_string("  {\n")
    let mut c = 0
    while c < header.length() {
      let value = if c < rows[r].length() { rows[r][c] } else { "" }
      out.write_string("    \"")
      out.write_string(json_escape(header[c]))
      out.write_string("\": \"")
      out.write_string(json_escape(value))
      out.write_string("\"")
      if c + 1 < header.length() {
        out.write_string(",")
      }
      out.write_string("\n")
      c = c + 1
    }
    out.write_string("  }")
    if r + 1 < rows.length() {
      out.write_string(",")
    }
    out.write_string("\n")
    r = r + 1
  }
  out.write_string("]")
  out.to_string()
}

///|
/// A short data-quality summary of rows (header included in the row
/// count): total rows, widest row, empty/null-marker cells and exact
/// duplicate rows. Handy as a before/after cleaning report.
pub fn data_quality_report(rows : Array[Array[String]]) -> String {
  let mut width = 0
  let mut empty_cells = 0
  for row in rows {
    if row.length() > width {
      width = row.length()
    }
    for field in row {
      if is_null_marker(field) {
        empty_cells = empty_cells + 1
      }
    }
  }
  let duplicates = rows.length() - dedupe_rows(rows).length()
  let out = StringBuilder()
  out.write_string("rows=")
  out.write_string(rows.length().to_string())
  out.write_string(" width=")
  out.write_string(width.to_string())
  out.write_string(" empty_or_null_cells=")
  out.write_string(empty_cells.to_string())
  out.write_string(" duplicate_rows=")
  out.write_string(duplicates.to_string())
  out.to_string()
}
