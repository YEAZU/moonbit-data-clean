///|
/// Runnable example: clean a small messy CSV sample, print a short
/// data-quality report, then the cleaned CSV and pretty JSON.
fn main {
  let sample = "Name, City , Note\n" +
    " Alice , Beijing , \"likes, commas\"\n" +
    "\n" +
    "Alice,Beijing,\"likes, commas\"\n" +
    "Bob,NULL,-\n" +
    "Carol,Paris\n"
  println("before: " + @lib.data_quality_report(@lib.parse_csv(sample)))
  let cleaned = @lib.clean_csv_full(sample, "unknown")
  println("after:  " + @lib.data_quality_report(cleaned))
  println("cleaned rows:")
  println(@lib.rows_to_csv(cleaned))
  println("as JSON:")
  println(@lib.rows_to_json_pretty(cleaned))
}
