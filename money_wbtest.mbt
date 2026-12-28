///|
test "parse_amount scales each supported precision to cents" {
  assert_eq(parse_amount("0"), Some(0L))
  assert_eq(parse_amount("-0.00"), Some(0L))
  assert_eq(parse_amount("12"), Some(1200L))
  assert_eq(parse_amount("-12"), Some(-1200L))
  assert_eq(parse_amount("12.3"), Some(1230L))
  assert_eq(parse_amount("-0.1"), Some(-10L))
  assert_eq(parse_amount("0.29"), Some(29L))
  assert_eq(parse_amount("-0.01"), Some(-1L))
  assert_eq(parse_amount("00012.03"), Some(1203L))
}

///|
test "parse_amount enforces digit limits including leading zeros" {
  assert_eq(parse_amount("999999999999"), Some(99_999_999_999_900L))
  assert_eq(parse_amount("999999999999.99"), Some(99_999_999_999_999L))
  assert_eq(parse_amount("-999999999999.99"), Some(-99_999_999_999_999L))
  assert_eq(parse_amount("000000000000.01"), Some(1L))
  assert_eq(parse_amount("1000000000000"), None)
  assert_eq(parse_amount("-0000000000000.00"), None)
  assert_eq(parse_amount("999999999999999999999999999999999"), None)
}

///|
test "parse_amount rejects malformed signs and decimal parts" {
  for s in [
    "", "-", "+", "+1", "--1", "1-", "1-2", ".", ".5", "-.5", "1.",
    "1..0", "1.2.3", "1.-2", "0.000", "-1.234",
  ] {
    assert_eq(parse_amount(s), None)
  }
}

///|
test "parse_amount rejects whitespace, other notation and non-ASCII digits" {
  for s in [
    " 1", "1 ", "1 2", "1\n", "\t1", "1e2", "1E-2", "1,000", "1_000",
    "NaN", "Infinity", "１.２３", "١.٢", "−1", "1。2", "1€",
  ] {
    assert_eq(parse_amount(s), None)
  }
}
