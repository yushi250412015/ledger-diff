///|
/// Run with moon test. Both sides total 20.00, but no pairing can match.
test "two payments cancel in aggregate while every pairing has a shortfall" {
  let due = "id,amount\nA,13.00\nA,7.00"
  let paid = "id,amount\nA,8.00\nA,12.00"
  let groups = reconcile(due, paid).unwrap()
  assert_eq(groups.length(), 1)
  let (lo, hi) = groups[0].bounds.unwrap()
  assert_eq(lo.total_cents, 200L)
  assert_eq(hi.total_cents, 1000L)
  assert_eq(lo.links, [
    { order: 2, payment: 1, delta_cents: 100L },
    { order: 1, payment: 2, delta_cents: -100L },
  ])
  assert_eq(hi.links, [
    { order: 2, payment: 2, delta_cents: 500L },
    { order: 1, payment: 1, delta_cents: -500L },
  ])
}

///|
test "preserve leading zeroes, long identifiers, exact cents and first-seen order" {
  let due = "id,amount\n0007,9.90\n7,0.99\n9007199254740992,19.95\n9007199254740993,19.95"
  let paid = "id,amount\n7,1.00\n0007,9.90\n9007199254740993,19.94\n9007199254740992,19.95"
  let g = reconcile(due, paid).unwrap()
  assert_eq(g.map(x => x.id), ["0007", "7", "9007199254740992", "9007199254740993"])
  assert_eq(g.map(x => x.bounds.unwrap().0.links[0].delta_cents), [0L, 1L, 0L, -1L])
}

///|
test "unbalanced groups keep all source records and never fabricate matches" {
  let g = reconcile("id,amount\nD,0.10\nL,9\nD,0.20", "id,amount\nZ,1\nD,0.30").unwrap()
  assert_eq(g, [
    { id: "D", orders: [1, 3], payments: [2], bounds: None },
    { id: "L", orders: [2], payments: [], bounds: None },
    { id: "Z", orders: [], payments: [1], bounds: None },
  ])
}

///|
test "repeated equal rows and negative amounts" {
  let csv = "id,amount\nX,-0.03\nX,-0.03\nX,0\nX,0.04\nX,0.04"
  let (lo, hi) = reconcile(csv, csv).unwrap()[0].bounds.unwrap()
  assert_eq(lo.total_cents, 0L)
  assert_eq(hi.total_cents, 28L)
  assert_eq(lo.links.map(x => x.payment), [1, 2, 3, 4, 5])
  assert_eq(hi.links.map(x => x.payment), [5, 4, 3, 2, 1])
}

///|
test "record offsets count a quoted newline once" {
  let csv = "id,amount\r\n\"A,\nB\",-2.00\r\nY,0"
  let g = reconcile(csv, csv).unwrap()
  assert_eq(g[0].id, "A,\nB")
  assert_eq(g[1].orders, [2])
  assert_eq(g[1].payments, [2])
}

///|
test "stop with a source and record number instead of rounding or skipping data" {
  let header = "id,amount"
  assert_eq(reconcile(header, header), Ok([]))
  assert_eq(reconcile("", header), Err("orders: expected id,amount header"))
  assert_eq(reconcile(header, "id,amount\nx,0.001"), Err("payments record 1: invalid amount"))
  assert_eq(reconcile("id,amount\n ,1", header), Err("orders record 1: empty ID"))
  assert_eq(reconcile("id,amount\nx,1\ny,1,1", header), Err("orders record 2: expected two fields"))
  assert_eq(reconcile(header, "id,amount\n\""), Err("payments: invalid CSV syntax"))
}

///|
test "extreme supported amount and negative refund" {
  let g = reconcile("id,amount\nx,999999999999.99", "id,amount\nx,-999999999999.99").unwrap()
  let (lo, hi) = g[0].bounds.unwrap()
  assert_eq(lo.total_cents, 199999999999998L)
  assert_eq(lo, hi)
}
