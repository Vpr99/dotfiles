---
name: aip-160-filtering
description: Write, debug and review AIP-160 filter strings and filter APIs. Use for Workshop `filter` / `order_by` strings (internal/filtering, internal/ordering, ui/lib/aip160.ts), for errors such as "filter has mismatched arg count", and when reviewing List/Search endpoints or proto request messages with a filter field against Google AIP-160. Workshop's dialect differs from the spec in many places, and this skill lists each difference.
---

# AIP-160 filtering

Two jobs:

1. **Workshop filters.** Write or debug a filter string that Workshop's parser must accept. Use the [Workshop dialect](#workshop-dialect). It wins over the spec.
2. **API design review.** Audit a List/Search API against [AIP-160](https://google.aip.dev/160). Use the [spec checklist](#spec-checklist-api-design-review).

Not for: CEL expressions, full-text ranking, SQL WHERE clauses.

## Workshop dialect

The parser is `internal/filtering` (filter) and `internal/ordering` (order_by) in the `workshop` repo. Both wrap `go.einride.tech/aip`. `filter.go` walks the parsed tree into SQL with `?` args. It checks each field and argument against the proto message the handler passes in.

Each row below was run through `filtering.NewQuery` (or `ordering.NewQuery`) on `main` (2026-11-12), against `workshop.v1.Host` and `workshop.v1.Event`. Re-run before you trust a row that the code may have changed (see [Verify](#verify-a-claim)).

| Topic | Workshop | Spec says |
| --- | --- | --- |
| Field names | Proto snake_case only. `last_sync` works. `lastSync` fails: `field "lastSync" referenced in filter does not exist or is not exported`. | snake_case, camelCase allowed if documented |
| Traversal | One dot only: `host.uuid = 'x'` works on `Event`. `host.uuid.x` fails. | Any depth |
| `:` | `ILIKE` on a string field. No wildcards are added: `hostname:'foo'` is a case-insensitive equality. Add `%` / `_` yourself: `hostname:'%foo%'`. | "Has": membership, key presence |
| `*` | A literal character. `hostname = '*.corp'` matches only that string. | Wildcard in `=` |
| Repeated field contains | `IN('dev', tags)` becomes `? = ANY(tags)`. One value per `IN`. For several values, OR them: `IN('a', tags) OR IN('b', tags)`. `IN('a', 'b', tags)` produces broken SQL. Do not use `:` on a repeated field: it emits `tags ILIKE ?` on an array. | `tags:"dev"` |
| Scalar in-list | `IN(hostname, 'a', 'b')` becomes `hostname IN (?,?)`. | Not in spec |
| Repeated field size | `tags.count > 1` becomes `CARDINALITY(...)`. Only on repeated fields. | Not in spec |
| Enums | A number (`last_seen_client_mode = 1`) or the quoted, case-sensitive full value name (`= 'MONITOR'`). A bare name (`= MONITOR`) fails with "filter has mismatched arg count". `'monitor'` fails with "argument monitor is not valid for the enum". `<` / `>` work and compare the numbers. | Bare name; `=` / `!=` only |
| Timestamps | Unix seconds: `last_sync > 946688400`. An RFC 3339 string fails ("isn't convertible to type of field"). A bare RFC 3339 value fails to parse. | RFC 3339 |
| Relative time | `NOW()`, `ADD(x, n)`, `SUB(x, n)` in seconds: `last_sync > SUB(NOW(), 3600)`. | Functions must be documented |
| Durations | A duration literal (`last_sync > 20s`) fails to parse. Use seconds as a number. | `20s` |
| Null | `field = NULL` becomes `IS NULL`. `field != NULL` becomes `IS NOT NULL`. | Not in spec |
| Booleans | Unquoted `true` / `false`. `'true'` fails ("isn't convertible"). | Same |
| Strings | `'single'` and `"double"` quotes both work. The builder emits single quotes. | Double quotes |
| Escapes | The lexer rejects unknown escapes, so `'a\%'` fails to parse. A literal `%` or `_` in an `ILIKE` pattern needs two backslashes in the filter string: `hostname:'a\\%'`. Escape for LIKE first, then for the string literal. | Not in spec |
| Bare literals | `homer` alone fails with "filter has mismatched arg count". Always name a field. | Match any field |
| Field on the right | `hostname = other_field` fails with "filter has mismatched arg count". | Invalid |
| Negation | `NOT a` and `-a` both become `NOT (...)`. | Same |
| Precedence | `OR` binds tighter than `AND`: `a OR b AND c` is `(a OR b) AND c`. Use parentheses. | Same |
| Usernames | Fields with the `(workshop.v1.normalized_username)` option lowercase the argument. | Not in spec |
| Columns | A field maps to a column by name. A handler can rename it with `QueryStringOverride`. | Not in spec |
| order_by | `internal/ordering`: AIP-132 `field desc, other`, snake_case, checked against the message. `desc` must be lowercase: `hostname DESC` fails with "invalid format". | AIP-132 |

"filter has mismatched arg count" means a field has no value next to it. The usual causes are a bare enum name, a bare literal and a field on the right side.

### Errors from handlers

Most handlers wrap a bad filter as `INVALID_ARGUMENT`. On 2026-11-12 two did not:

- `internal/api/designated_approver_requests.go` returns the raw error.
- `internal/api/risk_engine_results.go` wraps it as a database error.

### Building filters in the UI

Use `filter(Schema)` and `orderBy(Schema, ...)` from `@/lib/aip160` (`ui/lib/aip160.ts`, added by workshop PR #3050). Do not build filter strings with template literals. The builder:

- Takes camelCase paths and emits snake_case.
- Allows at most one dot in a path, the same as the parser (workshop PR #3051).
- Does both escape layers.
- Emits numeric enums and Unix-second timestamps.
- Has `eq`, `ne`, `gt`, `gte`, `lt`, `lte`, `contains`, `startsWith`, `endsWith`, `iEq`, `in`, `hasAny`, `isNull`, `isNotNull`, plus `and`, `or` and `not`.
- Has `raw()` as an unescaped escape hatch. Avoid it.

`ui/lib/aip160.contract.test.ts` writes `internal/filtering/testdata/aip160_ts_golden.jsonl`, and `internal/filtering/ts_golden_test.go` runs those strings through the real parser.

### Verify a claim

`api/gen` is not committed. In a worktree, run `buf generate --template buf.backend.gen.yaml`. Then add a scratch `_test.go` to `internal/filtering` that prints `NewQuery(filter, &apipb.Host{})` with `QueryString()` and `Args()`, and run `go test -run <Name> -v ./internal/filtering/`. Keep the scratch file out of commits (use `go test -overlay`, or delete it).

`internal/filtering/doc.go` says "Functions are unsupported". That is stale: `IN`, `NOW`, `ADD` and `SUB` work.

## Spec checklist (API design review)

This is the AIP-160 spec. Workshop departs from it (see above). For a Workshop endpoint, report a departure only when it is new or undocumented.

**Shape**
- [ ] One filter field on the request message, typed `string`, named `filter`
- [ ] No parallel structured filter fields (`status_filter`, `created_after`). They belong inside the string
- [ ] Documented which fields bare literals match (if supported)

**Operators**
- [ ] `AND`, `OR`; `OR` binds tighter than `AND`
- [ ] Negation: both `NOT a` and `-a`, if either
- [ ] Comparison `=`, `!=`, `<`, `>`, `<=`, `>=` for string, number, timestamp, duration. The spec allows only `=` / `!=` for booleans and enums
- [ ] Has (`:`) for repeated fields, maps and messages
- [ ] Field on the left, literal on the right

**Types**
- [ ] Enums: case-sensitive string form
- [ ] Booleans: `true` / `false`
- [ ] Durations: number plus `s` (`20s`, `1.2s`)
- [ ] Timestamps: RFC 3339 (`2012-04-21T11:30:00-04:00`)
- [ ] String `=` supports the `*` wildcard (`a = "*.foo"`)

**Traversal (`.`)**
- [ ] Real proto field names (snake_case), not aliases
- [ ] No traversal through repeated fields (except with `:`)
- [ ] `INVALID_ARGUMENT` for undefined fields on messages
- [ ] Documented behavior for undefined map or struct keys
- [ ] An unset non-primitive link skips the entry, also for `!=`

**Validation**
- [ ] An invalid filter returns `INVALID_ARGUMENT`, not 500 and not an empty list
- [ ] Type mismatches rejected (`age=hello` on an int field)
- [ ] Enum values checked against the allowed set
- [ ] Every departure from AIP-160 is documented

## Anti-patterns to flag

1. **Structured filter objects.** `FilterRequest { name, status, created_after }` should be one `string filter`.
2. **Hand-built filter strings.** In the Workshop UI, use `@/lib/aip160`. Template literals skip escaping.
3. **Field on the right.** `a = b.c` is invalid.
4. **Index access on repeated fields.** `tags[0]` and `tags.0` are invalid. In Workshop, use `IN('x', tags)`.
5. **`:` on a Workshop repeated field.** It emits `ILIKE` on an array. Use `IN('x', tags)`.
6. **Undocumented camelCase.** Proto fields are snake_case.
7. **Silent failure on a bad filter.** An empty list or 500 instead of `INVALID_ARGUMENT`.
8. **Examples without parentheses.** `a AND b OR c` reads wrong because `OR` binds tighter.
9. **Custom operators.** Extensions go through `call(arg...)` and are documented.

## Workflow

1. Find the request type and the handler for the List/Search endpoint.
2. For a Workshop endpoint, find the message passed to `filtering.NewQueryFromRequest` and any `QueryStringOverride` map. Filter fields come from that message, not from the request.
3. Run the checklist against the diff. For Workshop, check filter strings against the dialect table.
4. Cite the AIP-160 section or dialect row for each failure, and propose a fix.
5. Group findings: must fix, should fix.

## Output format

```
## AIP-160 audit: <endpoint name>

### Must fix
- <issue> (<file>:<line>): <citation>

### Should fix
- <issue> (<file>:<line>): <citation>

### Notes
- <documented, accepted departures>
```

## Reference

- [REFERENCE.md](REFERENCE.md): spec operator tables, type coercion, traversal and has-operator details
- [AIP-160](https://google.aip.dev/160)
- [EBNF grammar](https://google.aip.dev/assets/misc/ebnf-filtering.txt)
