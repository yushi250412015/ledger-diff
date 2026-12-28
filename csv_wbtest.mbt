///|
test "CSV empty input, blank records, and empty quoted field" {
  assert_eq(parse_csv(""), Some([]))
  assert_eq(parse_csv("\n\r\n"), Some([[""], [""]]))
  assert_eq(parse_csv("\"\""), Some([[""]]))
}

///|
test "CSV accepts LF and CRLF without inventing a final record" {
  let expected = Some([["a", "b"], ["1", "2"]])
  assert_eq(parse_csv("a,b\r\n1,2"), expected)
  assert_eq(parse_csv("a,b\n1,2\r\n"), expected)
  assert_eq(parse_csv("a,b\r\n1,2\n"), expected)
}

///|
test "CSV keeps leading, interior, and trailing empty fields" {
  assert_eq(parse_csv(","), Some([["", ""]]))
  assert_eq(parse_csv(",a,,\r\nb,"), Some([["", "a", "", ""], ["b", ""]]))
  assert_eq(parse_csv("\"a\",\"\",b,\n"), Some([["a", "", "b", ""]]))
}

///|
test "CSV quoted fields preserve commas, escaped quotes, CRLF, and LF" {
  assert_eq(
    parse_csv("\"a,b\",\"c\"\"d\"\r\n\"x\r\ny\nz\",\"\"\"\""),
    Some([["a,b", "c\"d"], ["x\r\ny\nz", "\""]]),
  )
  assert_eq(parse_csv("\"a\rb\""), Some([["a\rb"]]))
}

///|
test "CSV keeps Unicode, whitespace, and a leading BOM as data" {
  assert_eq(
    parse_csv("\uFEFF订单,说明\n 001 ,\"茶🍵，café\t\""),
    Some([["\uFEFF订单", "说明"], [" 001 ", "茶🍵，café\t"]]),
  )
}

///|
test "CSV rejects misplaced quotes and incomplete records" {
  assert_eq(parse_csv("a\"b,c"), None)
  assert_eq(parse_csv("\"a\"b,c"), None)
  assert_eq(parse_csv("\"a\" ,b"), None)
  assert_eq(parse_csv("good,row\n\"unterminated\n"), None)
  assert_eq(parse_csv("\"a\"\""), None)
  assert_eq(parse_csv("a\rb"), None)
  assert_eq(parse_csv("a\r"), None)
}
