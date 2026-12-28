///|
priv enum CsvState {
  CsvStart
  CsvBare
  CsvQuoted
  CsvClosed
  CsvNeedLF
}

///|
/// Parse comma-delimited records with LF or CRLF terminators. Preserve the
/// contents of quoted fields verbatim, except for doubled double quotes.
/// The caller is responsible for the BOM, header, and row widths.
fn parse_csv(s : String) -> Array[Array[String]]? {
  let rows : Array[Array[String]] = []
  let mut row : Array[String] = []
  let field = StringBuilder()
  let mut state = CsvState::CsvStart
  for ch in s.iter() {
    match (state, ch) {
      (CsvNeedLF, '\n') => { state = CsvStart }
      (CsvNeedLF, _) => return None
      (CsvQuoted, '"') => { state = CsvClosed }
      (CsvQuoted, _) => field.write_char(ch)
      (CsvStart, '"') => { state = CsvQuoted }
      (CsvClosed, '"') => {
        field.write_char(ch)
        state = CsvQuoted
      }
      (CsvBare, '"') => return None
      (_, ',') => {
        row.push(field.to_string())
        field.reset()
        state = CsvStart
      }
      (_, '\r') | (_, '\n') => {
        row.push(field.to_string())
        field.reset()
        rows.push(row)
        row = []
        state = if ch == '\r' { CsvNeedLF } else { CsvStart }
      }
      (CsvClosed, _) => return None
      _ => {
        field.write_char(ch)
        state = CsvBare
      }
    }
  }
  match state {
    CsvQuoted | CsvNeedLF => None
    // A nonempty row here ends with a comma and still needs its final field.
    CsvStart if row.length() == 0 => Some(rows)
    _ => {
      row.push(field.to_string())
      rows.push(row)
      Some(rows)
    }
  }
}
