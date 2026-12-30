# FERPA and small-cell suppression

FERPA (the Family Educational Rights and Privacy Act) protects student
education records such as grades, enrollment and advising notes. A school may
publish aggregate statistics only if no individual student can be identified
from them. With small groups that is easy to get wrong: "1 of 3 Native
Hawaiian students in the 2024 Term 2 MBA cohort left" points to a person.

All data in this repo is synthetic, but the pipeline is built as if it were
real.

## Three layers

| Schema | Holds | Who reads it |
|---|---|---|
| `restricted` | Row-level facts (`fct_student_term`), unsuppressed counts, AI outputs and risk scores | Institutional research; advisors through row access policies |
| `marts` | Dimensions (`dim_student`, `dim_program`, SCD2 program history) | Analysts, with demographic columns masked |
| `reporting` | Suppressed aggregates only | Anyone, including dashboards and public reports |

## The rules in `dbt/macros/suppression.sql`

With threshold *k* (default 10, set by `var('suppression_threshold')`):

1. **Primary suppression.** Hide any cell with fewer than *k* students.
2. **Complementary suppression.** If a group (program and cohort) has exactly
   one hidden cell, hide the next smallest cell too. Otherwise the hidden
   value equals the group total minus the visible cells.
3. **Rate suppression.** Hide a rate when the retained count or the
   not-retained count is under *k*. A 97% rate over 40 students says one
   student left.

## How it is tested

- `tests/assert_no_small_cells_published.sql`: no visible count under *k*.
- `tests/assert_complementary_suppression.sql`: no group with a single
  hidden cell.
- `tests/assert_rates_hide_small_complements.sql`: no visible rate whose
  numerator or complement is under *k*.
- `models/marts/reporting/_unit_tests.yml`: a dbt unit test with hand-built
  rows, which proves the complementary rule fires (the synthetic data rarely
  triggers it).

## Limits

Suppression is one layer, not the whole answer. Repeated releases over time,
or two reports cut different ways, can still be combined to recover a small
cell. Real deployments also round or perturb published numbers and keep a log
of what has been released.
