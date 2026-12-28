///|
/// Parse -?[0-9]{1,12}(\.[0-9]{1,2})? into exact cents.
fn parse_amount(s : String) -> Int64? {
  let mut negative = false
  let mut whole_digits = 0
  let mut has_point = false
  let mut fraction_digits = 0
  let mut value = 0L
  for c in s {
    if c == '-' && !negative && whole_digits == 0 {
      negative = true
    } else if c == '.' && whole_digits > 0 && !has_point {
      has_point = true
    } else {
      if c < '0' || c > '9' {
        return None
      }
      if has_point {
        if fraction_digits == 2 {
          return None
        }
        fraction_digits += 1
      } else {
        if whole_digits == 12 {
          return None
        }
        whole_digits += 1
      }
      // At most 14 digits are accumulated, well within Int64.
      value = value * 10L + (c.to_int() - '0').to_int64()
    }
  }
  if whole_digits == 0 || (has_point && fraction_digits == 0) {
    return None
  }
  let cents = match fraction_digits {
    0 => value * 100L
    1 => value * 10L
    _ => value
  }
  if negative {
    Some(-cents)
  } else {
    Some(cents)
  }
}
