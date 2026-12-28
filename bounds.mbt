///|
/// A possible link, not an assertion that these two records correspond.
/// Record numbers start at 1 after the header, even for multiline CSV.
#derive(Eq, Debug)
pub struct Link {
  order : Int
  payment : Int
  delta_cents : Int64
}

///|
/// A tight endpoint of the sum of absolute differences, with its witness.
#derive(Eq, Debug)
pub struct Endpoint {
  total_cents : Int64
  links : Array[Link]
}

///|
/// Only non-empty equally sized groups have a pair of endpoints.
/// A duplicate key always needs review, even if both totals are zero.
#derive(Eq, Debug)
pub struct Group {
  id : String
  orders : Array[Int]
  payments : Array[Int]
  bounds : (Endpoint, Endpoint)?
}

///|
priv struct Entry {
  record : Int
  cents : Int64
}

///|
priv struct Bucket {
  left : Array[Entry]
  right : Array[Entry]
}

///|
/// Group in order of first appearance. Stop at the first malformed input.
fn ingest(
  csv : String,
  side : String,
  ids : Array[String],
  groups : Map[String, Bucket],
) -> String? {
  let rows = match parse_csv(csv) {
    None => return Some("\{side}: invalid CSV syntax")
    Some(rows) => rows
  }
  if rows.length() == 0 || rows[0] != ["id", "amount"] {
    return Some("\{side}: expected id,amount header")
  }
  for i in 1..<rows.length() {
    let row = rows[i]
    if row.length() != 2 {
      return Some("\{side} record \{i}: expected two fields")
    }
    let id = row[0]
    if id.trim().length() == 0 {
      return Some("\{side} record \{i}: empty ID")
    }
    let cents = match parse_amount(row[1]) {
      Some(v) => v
      None => return Some("\{side} record \{i}: invalid amount")
    }
    let bucket = match groups.get(id) {
      Some(found) => found
      None => {
        let fresh : Bucket = { left: [], right: [] }
        groups.set(id, fresh)
        ids.push(id)
        fresh
      }
    }
    let entries = if side == "orders" { bucket.left } else { bucket.right }
    // At 40,000 pairs and <2e14 cents per pair even the maximum fits Int64.
    if entries.length() == 40000 {
      return Some("\{side} record \{i}: group exceeds 40000 records")
    }
    entries.push({ record: i, cents, })
  }
  None
}

///|
fn by_amount(a : Entry, b : Entry) -> Int {
  if a.cents < b.cents {
    -1
  } else if a.cents > b.cents {
    1
  } else {
    a.record - b.record
  }
}

///|
/// For a <= b and c <= d, |a-c|+|b-d| <= |a-d|+|b-c|.
/// Uncrossing pairs yields the minimum. Crossing yields the maximum.
fn endpoint(left : Array[Entry], right : Array[Entry], reverse : Bool) -> Endpoint {
  let links : Array[Link] = []
  let mut total = 0L
  for i in 0..<left.length() {
    let a = left[i]
    let b = right[if reverse { right.length() - 1 - i } else { i }]
    let delta = b.cents - a.cents
    total += if delta < 0L { -delta } else { delta }
    links.push({ order: a.record, payment: b.record, delta_cents: delta })
  }
  { total_cents: total, links, }
}

///|
/// Compare two same-currency CSV exports with the exact header id,amount.
/// Each ID is independent. Within an ID every one-to-one match must be
/// admissible. Check those assumptions before using an endpoint.
pub fn reconcile(orders : String, payments : String) -> Result[Array[Group], String] {
  let ids : Array[String] = []
  let groups : Map[String, Bucket] = Map([])
  match ingest(orders, "orders", ids, groups) {
    Some(msg) => return Err(msg)
    None => ()
  }
  match ingest(payments, "payments", ids, groups) {
    Some(msg) => return Err(msg)
    None => ()
  }
  let reports : Array[Group] = []
  for id in ids {
    let bucket = groups[id]
    let left = bucket.left
    let right = bucket.right
    let orders = left.map(e => e.record)
    let payments = right.map(e => e.record)
    let bounds = if left.length() != right.length() {
      None
    } else {
      left.sort_by(by_amount)
      right.sort_by(by_amount)
      Some((endpoint(left, right, false), endpoint(left, right, true)))
    }
    reports.push({ id, orders, payments, bounds, })
  }
  Ok(reports)
}
