///|
test "parse_csv handles quoted fields and escaped quotes" {
  let rows = @moonbit-data-clean.parse_csv(
    "name,note\nAlice,\"hi, there\"\nBob,\"say \"\"ok\"\"\"\n",
  )
  assert_eq(rows.length(), 3)
  assert_eq(rows[1][1], "hi, there")
  assert_eq(rows[2][1], "say \"ok\"")
}

///|
test "parse_csv handles CRLF and empty input" {
  assert_eq(@moonbit-data-clean.parse_csv("").length(), 0)
  let rows = @moonbit-data-clean.parse_csv("a,b\r\n1,2\r\n")
  assert_eq(rows.length(), 2)
  assert_eq(rows[1][0], "1")
}

///|
test "clean_csv trims, drops empty rows, fills and dedupes" {
  let text = "name, city\n Alice , Beijing \n\nAlice,Beijing\nBob,\n"
  let rows = @moonbit-data-clean.clean_csv(text, "unknown")
  assert_eq(rows.length(), 3)
  assert_eq(rows[1][0], "Alice")
  assert_eq(rows[1][1], "Beijing")
  assert_eq(rows[2][0], "Bob")
  assert_eq(rows[2][1], "unknown")
}

///|
test "csv_to_json uses header as keys and escapes strings" {
  let json = @moonbit-data-clean.csv_to_json(
    "name,note\nAlice,\"a \"\"b\"\"\"\n", "",
  )
  assert_eq(json, "[{\"name\":\"Alice\",\"note\":\"a \\\"b\\\"\"}]")
  assert_eq(@moonbit-data-clean.csv_to_json("only,header\n", ""), "[]")
}

///|
test "rows_to_csv quotes fields that need it" {
  let rows = @moonbit-data-clean.parse_csv("a,b\n\"x,y\",plain\n")
  assert_eq(@moonbit-data-clean.rows_to_csv(rows), "a,b\n\"x,y\",plain\n")
}

///|
test "trim_string and is_empty_row" {
  assert_eq(@moonbit-data-clean.trim_string("  hi\t"), "hi")
  assert_eq(@moonbit-data-clean.is_empty_row(["", "  "]), true)
  assert_eq(@moonbit-data-clean.is_empty_row(["", "x"]), false)
}

///|
test "parse_csv skips a leading BOM" {
  let rows = @moonbit-data-clean.parse_csv("\u{FEFF}name,city\nAlice,Beijing\n")
  assert_eq(rows.length(), 2)
  assert_eq(rows[0][0], "name")
}

///|
test "null markers are filled, real values kept" {
  let rows = @moonbit-data-clean.clean_csv_full(
    "Name, City ,Note\nAlice,NULL,ok\nBob,n/a,-\nCarol,Paris,none\n", "unknown",
  )
  assert_eq(rows[0][0], "name")
  assert_eq(rows[0][1], "city")
  assert_eq(rows[1][1], "unknown")
  assert_eq(rows[2][1], "unknown")
  assert_eq(rows[2][2], "unknown")
  assert_eq(rows[3][2], "unknown")
}

///|
test "normalize_headers makes unique JSON-friendly keys" {
  let rows = @moonbit-data-clean.normalize_headers([
    ["User Name", "user-name", "", "User Name"],
    ["a", "b", "c", "d"],
  ])
  assert_eq(rows[0][0], "user_name")
  assert_eq(rows[0][1], "user_name_2")
  assert_eq(rows[0][2], "column")
  assert_eq(rows[0][3], "user_name_3")
  assert_eq(rows[1][0], "a")
}

///|
test "normalize_width pads ragged rows" {
  let rows = @moonbit-data-clean.normalize_width(
    [["a", "b", "c"], ["1"]],
    "unknown",
  )
  assert_eq(rows[1].length(), 3)
  assert_eq(rows[1][1], "unknown")
  assert_eq(rows[1][2], "unknown")
}

///|
test "dedupe_by_column keeps first row per key" {
  let rows = @moonbit-data-clean.dedupe_by_column(
    [["id", "name"], ["1", "Alice"], ["1", "Alicia"], ["2", "Bob"]],
    0,
  )
  assert_eq(rows.length(), 3)
  assert_eq(rows[1][1], "Alice")
  assert_eq(rows[2][1], "Bob")
  assert_eq(@moonbit-data-clean.dedupe_by_column(rows, 9).length(), 3)
}

///|
test "json_escape handles control characters" {
  assert_eq(@moonbit-data-clean.json_escape("a\u{1}b"), "a\\u0001b")
  assert_eq(@moonbit-data-clean.json_escape("x\ty"), "x\\ty")
}

///|
test "rows_to_json_pretty indents objects" {
  let json = @moonbit-data-clean.rows_to_json_pretty([
    ["name", "city"],
    ["Alice", "Beijing"],
  ])
  assert_eq(
    json, "[\n  {\n    \"name\": \"Alice\",\n    \"city\": \"Beijing\"\n  }\n]",
  )
}

///|
test "data_quality_report counts problems" {
  let report = @moonbit-data-clean.data_quality_report([
    ["name", "city"],
    ["Alice", ""],
    ["Alice", ""],
  ])
  assert_eq(report, "rows=3 width=2 empty_or_null_cells=2 duplicate_rows=1")
}

///|
test "parse_csv ignores spaces before an opening quote" {
  let rows = @moonbit-data-clean.parse_csv(
    "name, note\n Alice , \"likes, commas\"\nAlice,\"likes, commas\"\n",
  )
  assert_eq(rows.length(), 3)
  assert_eq(rows[1].length(), 2)
  assert_eq(rows[1][1], "likes, commas")
  // The spaced and unspaced copies clean to the same row and dedupe.
  let cleaned = @moonbit-data-clean.clean_csv_full(
    "Name, Note\n Alice , \"likes, commas\"\nAlice,\"likes, commas\"\n", "unknown",
  )
  assert_eq(cleaned.length(), 2)
  assert_eq(cleaned[1][1], "likes, commas")
}
