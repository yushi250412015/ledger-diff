# ledger-diff

Offline reconciliation of order and payment exports in MoonBit.

An order for 0.99 is paid at 1.00. A second order for 19.95 is paid at 19.94.
Both exports total 20.94, yet two payments need review. Ledger Diff is being
built to trace such differences to the original records without sending the
files to a service.

## Parser contracts

- Read comma-separated records with LF or CRLF, quoted fields, escaped quotes
  and quoted newlines. Reject unfinished quotes and bare CR record separators.
- Convert decimal amounts directly to signed 64-bit cents. Accept an optional
  minus, 1–12 ASCII integer digits and an optional 1–2 digit fractional part.
  Reject exponent notation, grouping separators and sub-cent values.
- Keep identifiers as text. The planned join will retain every occurrence of
  duplicate keys for review, with no automatic merging or refund decisions.

## Development

Use the current [MoonBit toolchain](https://www.moonbitlang.com/download/).
Run from the repository root.

```sh
moon version --all
moon check
moon test
```

The first milestone contains the two parsers and their white-box tests.
Verification against the MoonBit toolchain is pending. All examples are synthetic.
AI assistance was used for design, implementation, test cases and documentation.

## License

[MIT](LICENSE)
