# Match a Call Pattern Outside Strings and Comments

Like `regmatches(lines, gregexpr(pattern, lines))`, but keeps only
matches that begin in code. A call such as
[`library("pkg")`](https://rdrr.io/r/base/library.html) quotes its
argument, so the line cannot be masked before matching; instead each
match is kept when its first character survives
[`mask_strings_and_comments`](https://rgt47.github.io/zzrenvcheck/reference/mask_strings_and_comments.md),
which blanks string contents and comments without changing the line's
length. This drops a call written inside a string, e.g.
`cat("library(pkg)\n", file = f)`, or inside a trailing comment.

## Usage

``` r
code_matches(lines, pattern)
```

## Arguments

- lines:

  Character vector of code lines.

- pattern:

  Perl regular expression; its match must start at the call name.

## Value

List of character vectors, one per line, as
[`regmatches()`](https://rdrr.io/r/base/regmatches.html) returns.
