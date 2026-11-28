# Changelog

## zzrenvcheck 0.11.2

### Bug fixes

- **Code that never runs is no longer a dependency.** An R Markdown or
  Quarto chunk with `#| eval: false`, or `eval=FALSE` in its header, was
  scanned like any other, so a teaching example such as
  `usethis::create_package()` failed the gate. Such chunks are now
  skipped, as
  [`renv::dependencies()`](https://rstudio.github.io/renv/reference/dependencies.html)
  skips them. Only a literal false counts; `!expr`, variables, and a
  document-level `execute:` default are treated as evaluated.
- **[`library()`](https://rdrr.io/r/base/library.html),
  [`require()`](https://rdrr.io/r/base/library.html), and
  [`requireNamespace()`](https://rdrr.io/r/base/ns-load.html) inside a
  string or a trailing comment are no longer calls.** Code that writes a
  script, such as `cat('library(pkg)\n', file = f)`, reported `pkg` as a
  dependency. Quoted arguments of real calls, such as
  [`library("pkg")`](https://rdrr.io/r/base/library.html), are still
  read, as are roxygen example lines.
- **Version pins in R Markdown and Quarto prose are ignored.** The pin
  scan did not mask prose as the name scan does, so an inline span such
  as `` `pak('survival@3.5-8')` `` in an explanation reported a version
  conflict with `renv.lock`.

## zzrenvcheck 0.11.1

### Bug fixes

- **The lockfile warning says where each package came from.** It read
  ‘Found N packages in DESCRIPTION but not in renv.lock’ for every
  package missing from the lockfile, including those used only in code
  (for example in `analysis/`), which are not in DESCRIPTION. It now
  gives the total and lists the declared and the code-only packages
  separately.
- **The manual fix advice no longer relies on an auto-snapshot exit
  hook.** It ended with
  [`q() # Auto-snapshot on exit`](https://rdrr.io/r/base/quit.html),
  which zzcollab no longer does by default. It now says to run
  [`renv::snapshot()`](https://rstudio.github.io/renv/reference/snapshot.html)
  and review the `renv.lock` diff.

## zzrenvcheck 0.11.0

### New features

- **`skip_image_pkgs` and `image` arguments.** With
  `check_packages(skip_image_pkgs = TRUE)`, packages already installed
  in the project’s Docker image (outside the renv project library) are
  excluded from both the DESCRIPTION and the `renv.lock` checks, and so
  are never added by `auto_fix`; they are pinned by the image digest
  instead. `image` names the image to query (default `basename(path)`,
  the zzcollab `PACKAGE_NAME` convention). Requires Docker and a built
  image.

### Breaking changes

- A project without a `DESCRIPTION` now fails the check (see below), and
  a non-interactive `cleanup = TRUE` run can now fail. Scripts that
  relied on either passing should pass `error_on_fail = FALSE` or, as
  zzcollab does for a bare compendium, skip the check when there is no
  `DESCRIPTION`.

### Bug fixes

- **A missing DESCRIPTION now fails the check.**
  [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md)
  returned `invisible(NULL)` when the project had no `DESCRIPTION`, even
  with `error_on_fail = TRUE`, so a CI gate passed on a project it had
  not validated. It now returns `status = "fail"` with
  `reason = "missing_description"` and signals
  `zzrenvcheck_validation_failure` when `error_on_fail` is TRUE.

- **The post-fix re-check now uses the caller’s settings.** With
  `auto_fix = TRUE` and `error_on_fail = TRUE`,
  [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md)
  re-checks the repaired files before deciding whether to fail. That
  re-check dropped `compendium`, `skip_image_pkgs`, and `image`, so it
  ran with `compendium = "auto"` and no image-package exemption. A fix
  that succeeded under the caller’s rules could then fail the gate, for
  example by requiring a `scripts/`-only package in DESCRIPTION under an
  explicit `compendium = TRUE`, or by flagging packages that
  `skip_image_pkgs = TRUE` had exempted. The re-check now forwards all
  three arguments.

- **`cleanup = TRUE` now honors `error_on_fail` and the caller’s
  settings.** `check_packages(cleanup = TRUE)` returned the result of
  [`sync_packages()`](https://rgt47.github.io/zzrenvcheck/reference/sync_packages.md)
  directly, forwarding only `strict`, `path`, and `verbose`. It never
  signaled a failure, so a CI step using `cleanup = TRUE` had no gate,
  and because `error_on_fail` defaults to `!interactive()` this applied
  to every `Rscript` cleanup call. It also ignored `transitive`,
  `skip_image_pkgs`, and `image`. The sync now receives those three
  arguments, and with `error_on_fail = TRUE` the synced files are
  re-checked with the same `strict`, `compendium`, `versions`,
  `skip_image_pkgs`, and `image` settings. An error of class
  `zzrenvcheck_validation_failure` is raised only if issues remain, for
  example a version conflict, which the sync does not repair. A
  non-interactive cleanup run that previously succeeded can now fail.

- **Documentation regenerated.** `man/check_packages.Rd` and
  `man/sync_packages.Rd` now document `skip_image_pkgs` and `image`,
  which removes the `R CMD check` codoc WARNING.

## zzrenvcheck 0.10.0

### New feature

- **Research-compendium archetype exemption.**
  [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md)
  gains a `compendium` parameter (`"auto"`, `TRUE`, `FALSE`; default
  `"auto"`). In compendium mode (activated automatically when an
  `analysis/` directory is present at the project root), only packages
  used in `R/` are required in DESCRIPTION; packages used only in
  `analysis/` or `scripts/` need only appear in `renv.lock`. This
  matches the archetype-conditional rule documented in the book
  *Reproducible Research for the Health Sciences* (ch. 4). The
  `renv.lock` completeness check is unchanged in both modes: every
  package used anywhere (including `analysis/`) must be locked. A new
  internal constant `PACKAGE_API_DIRS` (`c("R")`) identifies the
  directories that form the package API.

## zzrenvcheck 0.9.0

### Breaking change

- **[`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md)
  now fails by default when not interactive.** The default is
  `error_on_fail = !interactive()`. Under `Rscript`, in a Makefile
  target, or in CI, a failed check signals a
  `zzrenvcheck_validation_failure` error, so the process exits with a
  nonzero status; an interactive console session still only reports.
  Previously the default was `FALSE`, so a non-interactive gate printed
  the failure and exited 0, and any script or CI step that did not pass
  `error_on_fail = TRUE` could never fail. CI should still pass
  `error_on_fail = TRUE` explicitly. Pass `error_on_fail = FALSE` to
  restore report-only behavior in a script.

- **With `auto_fix = TRUE`, the gate decides on what remains after the
  fix.** When `error_on_fail` is TRUE, the repaired files are re-checked
  quietly and the error is raised only if issues survive (for example a
  version conflict, which auto-fix does not repair, or a package that
  could not be added). The result gains `status_after_fix`.

### Correctness fixes

- **The auto-fix records the installed version.** A package added to
  `renv.lock` (without `transitive`) now gets the version installed in
  the current library, with its `Repository` field, or its GitHub remote
  fields when it was installed from GitHub. It previously recorded
  whatever version CRAN served at that moment, which can differ from the
  version the code was run against. The current CRAN version is used
  only when the package is not installed, and a message says so. The
  shell implementation (`modules/validation.sh`) mirrors this when
  `Rscript` is available.

- **A package added to DESCRIPTION by the auto-fix is locked in the same
  run.** It was previously added to `renv.lock` only on a second run,
  because the set of packages missing from the lockfile was computed
  before DESCRIPTION was fixed.

## zzrenvcheck 0.8.0

### Correctness fixes

- **[`requireNamespace()`](https://rdrr.io/r/base/ns-load.html) and
  [`loadNamespace()`](https://rdrr.io/r/base/ns-load.html) are now
  recognised.** These are the standard idioms for using an optional
  dependency, and the form CRAN expects for anything in `Suggests`.
  Neither matched the `require(` pattern, because `requireNamespace` is
  not followed by a parenthesis at that point, nor the `::` pattern,
  which needs the operator. A package used only through this idiom was
  therefore absent from the extracted dependency set: the package
  reported nothing wrong while the dependency went undeclared, which is
  precisely the failure this package exists to prevent.

- **A namespaced call with space around the operator is now found.** R
  accepts `pkg :: fn()`; the pattern required `pkg::` with no space, so
  such a call was missed.

- **Package names in comments and string literals are no longer
  counted.** Comment stripping was line-based, matching only lines that
  begin with `#`, so a trailing comment such as
  `x <- 1 # see dplyr::filter` contributed `dplyr`, as did any string
  containing a namespaced call. Both produced spurious “used in code but
  not declared” findings, which `check_packages(auto_fix = TRUE)` would
  then act on by adding a dependency the project does not have. The `::`
  extractor now runs over lines whose string contents and end-of-line
  comments have been blanked by a new internal
  [`mask_strings_and_comments()`](https://rgt47.github.io/zzrenvcheck/reference/mask_strings_and_comments.md).
  [`library()`](https://rdrr.io/r/base/library.html) and
  [`require()`](https://rdrr.io/r/base/library.html) still see the raw
  lines, since they legitimately take a quoted name.

### Tests

- New `test_extract_idioms.R` covers every idiom above in both
  directions: the three that were missed, the three that were counted in
  error, and the seven that already worked, so a future change cannot
  fix one direction by breaking the other.
- Suite grows from 150 assertions to 170.

## zzrenvcheck v0.7.0

- Auto-fix now places packages by role. A package used by the
  compendium’s own code in `R/` is added to `Imports`; one used only by
  `analysis/`, `scripts/`, `tests/`, or `vignettes/` is added to
  `Suggests`. Previously every added package went to `Imports`.

- Structural dependencies are honoured. Packages declared in `LinkingTo`
  or `Depends` (for example `Rcpp` for compiled code) are used via
  linkage or attachment, not
  [`library()`](https://rdrr.io/r/base/library.html)/`::`, so the code
  scanner never sees them. They are no longer reported as unused, and
  `sync`/`fresh` no longer removes them from `DESCRIPTION` or
  `renv.lock`.

## zzrenvcheck v0.6.0

- Code scanning is now chunk-aware for R Markdown and Quarto. Only
  fenced ```` ```{r} ```` code chunks and inline `` `r ...` `` spans are
  scanned for package references; markdown and LaTeX prose is ignored.
  Previously a `pkg::fn` written in prose (for example
  `\texttt{Exact::exact.test}` in a methods description, or
  `remotes::install_github(...)` in install instructions) was miscounted
  as a code dependency. Real usage in code chunks and inline code is
  still detected.

- [`extract_code_packages()`](https://rgt47.github.io/zzrenvcheck/reference/extract_code_packages.md)
  (and therefore
  [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md))
  now honours `.renvignore`. Files excluded from renv’s dependency scan
  (for example a host-rendered submission manuscript with its own
  toolchain) are excluded here too, so the two scanners agree. A
  gitignore-lite subset is supported (bare filenames, exact relative
  paths, globs, directory substrings); renv itself continues to apply
  full gitignore semantics.

## zzrenvcheck v0.5.0

- [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md)
  gains a `fresh` argument. When `TRUE` it rebuilds `renv.lock` from a
  clean code scan: every package used by the code, and its transitive
  dependencies, is re-resolved to the current repository version and
  overwritten in the lockfile, and packages no longer used by code are
  pruned. This is a deliberate version refresh (it can pull breaking
  updates), distinct from ordinary `auto_fix`, which reconciles presence
  but preserves existing pins. It is intended for use after a base image
  or repository-snapshot change; run it in the container so versions
  resolve against the pinned snapshot. `fresh` routes through
  [`sync_packages()`](https://rgt47.github.io/zzrenvcheck/reference/sync_packages.md),
  which also syncs DESCRIPTION. Default: `FALSE`.

## zzrenvcheck v0.4.0

- [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md)
  now validates **version consistency** across DESCRIPTION constraints,
  `renv.lock`, and version-pinned installs in code. Reproducibility
  requires that a package resolve to compatible versions everywhere; a
  mismatch (for example DESCRIPTION requires `>= 2.0.0` while
  `renv.lock` records `1.1.0`) is reported under a new ‘Version
  Conflicts’ section. Comparison is constraint-aware: an exact version
  must satisfy a DESCRIPTION constraint, and two exact pins must agree.
  The check is report-only and is controlled by the new `versions`
  argument (default `TRUE`). Results are returned in the
  `version_conflicts` element.
- Added
  [`extract_code_package_versions()`](https://rgt47.github.io/zzrenvcheck/reference/extract_code_package_versions.md),
  which extracts version-pinned installs from code. Recognized forms are
  pak and renv `@`-syntax (`pak::pak('dplyr@1.1.0')`, including
  vectorised and multi-argument calls) and the `remotes`/`devtools`
  `install_version()` function (named, positional, or
  `package =`/`version =` argument shapes). In addition to the usual
  scanned directories, reproducibility files (`Dockerfile`,
  `install.sh`, `Makefile`, `.Rprofile`) are scanned for pins, since
  these commonly drift from `renv.lock`.
- Version-like pins in the DESCRIPTION `Remotes:` field (for example
  `owner/repo@v1.1.0`) are parsed and reconciled against `renv.lock`.
- Added the `error_on_fail` argument to
  [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md).
  When `TRUE`, a failing validation raises a
  `zzrenvcheck_validation_failure` condition so that a non-interactive
  `Rscript` run exits non-zero, matching the shell script’s behavior.
  Default `FALSE` preserves the returned-result behavior.
- The shell validator (`modules/validation.sh`) mirrors all of the above
  through `check_version_conflicts()` and exits non-zero on any
  conflict.
- Corrected an over-broad path filter: files were skipped when any
  ancestor directory name merely contained a skip token (for example
  `renv`); the filter now matches a path segment.

### Known limitations

- pak requirement and keyword refs (`pkg@>=1.6.0`, `pkg@last`,
  `pkg@current`) are not exact pins and are not compared; only exact
  `pkg@version` pins are checked.
- Scanning is line-based, so a version pin split across multiple lines
  (for example a `pak::pak(c(...))` call with one package per line) is
  not detected.

## zzrenvcheck v0.3.2

- Added a vignette, ‘renv vs zzrenvcheck’, explaining how the two tools
  differ and complement each other (`renv` manages the environment;
  zzrenvcheck audits the code/DESCRIPTION/renv.lock declarations).
  `renv` is now listed under Suggests for the vignette.

- Fixed
  [`check_packages()`](https://rgt47.github.io/zzrenvcheck/reference/check_packages.md)
  and
  [`sync_packages()`](https://rgt47.github.io/zzrenvcheck/reference/sync_packages.md)
  adding the workspace’s own package to its DESCRIPTION Imports when a
  report calls `library(<own_pkg>)`. A package can no longer be made to
  depend on itself (a self-cycle that `R CMD check` rejects).

- Fixed a crash in
  [`check_installable()`](https://rgt47.github.io/zzrenvcheck/reference/check_installable.md)
  when reporting progress (‘Cannot find current progress bar’); the
  progress-bar id is now passed explicitly.

- Network-dependent tests now also require a configured CRAN mirror, so
  `R CMD check` no longer errors when run without one.

- Documented the `transitive` argument and added the missing `utils` and
  `stats` imports. `R CMD check` passes with no errors, warnings, or
  notes.

## zzrenvcheck v0.3.0

- Initial public release.
