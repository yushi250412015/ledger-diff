///|
/// Enumerate nondecreasing multisets. Retain each equal-valued occurrence.
fn samples(size : Int) -> Array[Array[Entry]] {
  let amounts = [-3L, -1L, 0L, 1L, 4L]
  let out : Array[Array[Entry]] = []
  fn grow_sample(prefix : Array[Entry], start : Int) -> Unit {
    if prefix.length() == size {
      out.push(prefix)
      return
    }
    for i in start..<amounts.length() {
      let next = prefix.copy()
      next.push({ record: next.length() + 1, cents: amounts[i] })
      grow_sample(next, i)
    }
  }
  grow_sample([], 0)
  out
}

///|
/// Enumerate all bijections, including permutations of equal values.
/// Intentionally independent of the production sort and witness builder.
fn enumerate_totals(a : Array[Entry], b : Array[Entry]) -> (Int64, Int64, Int) {
  let used = Array::make(b.length(), false)
  let mut count = 0
  let mut least = 1000L // Maximum in this grid is 5 * 7 cents.
  let mut greatest = -1L
  fn visit(i : Int, subtotal : Int64) -> Unit {
    if i == a.length() {
      count += 1
      if subtotal < least {
        least = subtotal
      }
      if subtotal > greatest {
        greatest = subtotal
      }
      return
    }
    for j in 0..<b.length() {
      if !used[j] {
        used[j] = true
        let x = a[i].cents
        let y = b[j].cents
        let cost = if x < y { y - x } else { x - y }
        visit(i + 1, subtotal + cost)
        used[j] = false
      }
    }
  }
  visit(0, 0L)
  (least, greatest, count)
}

///|
/// Check that the reported links really use each record exactly once.
fn replay(a : Array[Entry], b : Array[Entry], result : Endpoint) -> Bool {
  if result.links.length() != a.length() {
    return false
  }
  let left_seen = Array::make(a.length(), false)
  let right_seen = Array::make(b.length(), false)
  let mut sum = 0L
  for link in result.links {
    let i = link.order - 1
    let j = link.payment - 1
    if i < 0 || j < 0 || i >= a.length() || j >= b.length() {
      return false
    }
    if left_seen[i] || right_seen[j] {
      return false
    }
    left_seen[i] = true
    right_seen[j] = true
    let delta = b[j].cents - a[i].cents
    if link.delta_cents != delta {
      return false
    }
    sum += if delta < 0L { -delta } else { delta }
  }
  sum == result.total_cents
}

///|
test "every pairing for one to five records over a five-value grid" {
  let mut pairs = 0
  let mut permutations = 0
  for size in 1..<6 {
    let inputs = samples(size)
    for a in inputs {
      for b in inputs {
        let (least, greatest, count) = enumerate_totals(a, b)
        let lo = endpoint(a, b, false)
        let hi = endpoint(a, b, true)
        assert_eq(lo.total_cents, least)
        assert_eq(hi.total_cents, greatest)
        assert_eq(replay(a, b, lo), true)
        assert_eq(replay(a, b, hi), true)
        pairs += 1
        permutations += count
      }
    }
  }
  assert_eq(pairs, 22251)
  assert_eq(permutations, 2030545)
}
