# ledger-diff

Offline reconciliation of order and payment exports in MoonBit.

An order for 0.99 is paid at 1.00. A second order for 19.95 is paid at 19.94.
Both exports total 20.94, yet two payments need review. Ledger Diff traces
each difference to the original records. The library makes no network calls.

## What if an ID appears twice?

Suppose a batch ID covers two orders for 13.00 and 7.00, with two payments
of 8.00 and 12.00. The totals match. If there are no individual references,
**at least 2.00 and at most 10.00 in absolute differences** are possible.
This is a measure of row discrepancies, never a cash loss estimate.

| Pairing | Order record → payment record | Signed differences | Sum of absolute differences |
| --- | --- | --- | ---: |
| Minimum | 2 → 1, 1 → 2 | +1.00, −1.00 | 2.00 |
| Maximum | 2 → 2, 1 → 1 | +5.00, −5.00 | 10.00 |

Run the example in [bounds_wbtest.mbt](bounds_wbtest.mbt) with `moon test`.
The library expression below works in a test inside this package.

```moonbit
let due = "id,amount\nA,13.00\nA,7.00"
let paid = "id,amount\nA,8.00\nA,12.00"
let groups = reconcile(due, paid).unwrap()
let (lo, hi) = groups[0].bounds.unwrap()
assert_eq(lo.total_cents, 200L)
assert_eq(hi.total_cents, 1000L)
```

## Limits and interpretation

- Supply two decoded CSV strings, exact header `id,amount`, no BOM, one
  currency, and normalized decimal units. Preserve the IDs at export time.
- Each key defines its own group. Orders determine first-seen order, followed
  by payment-only IDs. Record numbers start at 1 after the header and count
  a quoted multiline field as part of one record.
- Within each group assume every one-to-one pairing is possible. If a date,
  currency, split payment or external reference restricts matches, subdivide
  first or review manually. When counts differ, `bounds` is `None` and the
  report still contains both lists of source records.
- For equal sizes, the two endpoints include signed deltas (paid minus due)
  and reproducible pairings. Actual matches can remain unknown even if the
  endpoints agree. Intermediate amounts need not be attainable.
- For a ≤ b and c ≤ d, |a−c| + |b−d| ≤ |a−d| + |b−c|. Exchanging an inverted
  pair cannot increase the minimum. Pairing in ascending order attains it.
  The reverse exchange gives the maximum. Ties use source record order.
  For n records, the sorts take O(n log n) time and storage is O(n) plus
  the CSV data. The 40,000-record cap per key per side keeps totals in Int64.

## Parser contracts

- Read comma-separated records with LF or CRLF, quoted fields, escaped quotes
  and quoted newlines. Reject unfinished quotes and bare CR record separators.
- Convert decimal amounts directly to signed 64-bit cents. Accept an optional
  minus, 1–12 ASCII integer digits and an optional 1–2 digit fractional part.
  Reject exponent notation, grouping separators and sub-cent values.
- Keep identifiers as text. Reject blank IDs and invalid amounts.
  Handle `Err` and missing bounds explicitly outside the fixed tests.

## Development

Use the current [MoonBit toolchain](https://www.moonbitlang.com/download/).
Run from the repository root.

```sh
moon version --all
moon check
moon build
moon test
moon test --target js
```

Check the [build results](https://github.com/yushi250412015/ledger-diff/actions)
for the tested revision. All examples are synthetic.
AI assistance was used for design, implementation, test cases and documentation.

The [permutation oracle](oracle_wbtest.mbt) independently enumerates 2,030,545
pairings across 22,251 pairs of sorted multisets of sizes 1–5 over
{−3, −1, 0, 1, 4} cents. It checks both totals and replays the two witnesses.
This finite check isolates the endpoint calculation. Separate CSV tests cover
unsorted inputs, identical amounts, refunds, uneven counts and malformed rows.

## License

[MIT](LICENSE)
