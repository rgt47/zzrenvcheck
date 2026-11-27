# Check Package Dependencies

Validates that all R packages used in code are properly declared in
DESCRIPTION and locked in renv.lock for reproducibility.

## Usage

``` r
check_packages(
  strict = TRUE,
  compendium = "auto",
  auto_fix = FALSE,
  cleanup = FALSE,
  verbose = TRUE,
  validate_sources = auto_fix,
  transitive = FALSE,
  versions = TRUE,
  fresh = FALSE,
  error_on_fail = !interactive(),
  skip_image_pkgs = FALSE,
  image = NULL,
  path = "."
)
```

## Arguments

- strict:

  Logical. If TRUE, scans tests/ and vignettes/ directories. Default:
  TRUE.

- compendium:

  Logical or `"auto"`. Controls which packages must appear in
  DESCRIPTION. When `TRUE`, only packages used in `R/` are required in
  DESCRIPTION; packages used only in `analysis/` or `scripts/` are
  allowed in `renv.lock` without a DESCRIPTION entry, because those
  directories hold analysis-only code, not the package API. When
  `FALSE`, every package found in any scanned directory must be in
  DESCRIPTION. When `"auto"` (the default), the mode is `TRUE` when an
  `analysis/` directory exists at `path` and `FALSE` otherwise.

- auto_fix:

  Logical. If TRUE, automatically adds missing packages. Default: FALSE.

- cleanup:

  Logical. If TRUE, syncs to code (adds missing, removes unused) by
  calling
  [`sync_packages`](https://rgt47.github.io/zzrenvcheck/reference/sync_packages.md)
  with the same `strict`, `transitive`, `skip_image_pkgs`, and `image`
  settings. `auto_fix` and `validate_sources` do not apply. With
  `error_on_fail = TRUE`, the synced files are then re-checked as
  described under `error_on_fail`. Default: FALSE.

- verbose:

  Logical. If TRUE, lists all issues found. Default: TRUE.

- validate_sources:

  Logical. If TRUE, checks if packages are installable from
  CRAN/Bioconductor/GitHub before adding. Default: TRUE when auto_fix.

- transitive:

  Logical. If TRUE, also resolve and add transitive dependencies when
  fixing renv.lock. Default: FALSE.

- versions:

  Logical. If TRUE, check that package versions are consistent across
  DESCRIPTION constraints, renv.lock, and code install pins. Default:
  TRUE.

- fresh:

  Logical. If TRUE, rebuild renv.lock from a clean code scan,
  re-resolving every package and its transitive dependencies to the
  current repository versions instead of preserving existing pins, and
  pruning packages no longer used by code. A deliberate version refresh
  (it can pull breaking updates); ordinary `auto_fix` keeps pinned
  versions. Routes through
  [`sync_packages`](https://rgt47.github.io/zzrenvcheck/reference/sync_packages.md).
  Default: FALSE.

- error_on_fail:

  Logical. If TRUE, raise an error (rather than returning) when
  validation fails. With `auto_fix = TRUE` or `cleanup = TRUE`, the
  files are re-checked after fixing or syncing, with the same `strict`,
  `compendium`, `versions`, `skip_image_pkgs`, and `image` settings, and
  the error is raised only if issues remain (under `cleanup`, the
  condition's `result` is the re-check result). An error makes a
  non-interactive `Rscript` run exit with a non-zero status. The
  signalled condition has class `zzrenvcheck_validation_failure` and
  carries the result list in its `result` field. Default:
  `!interactive()`, so a failed check stops a script, a Makefile target,
  or a CI job, while an interactive console session only reports. Pass
  `error_on_fail = TRUE` explicitly in CI so the gate does not depend on
  how R was started.

- skip_image_pkgs:

  Logical. If TRUE, packages already installed in the Docker image
  (site-library and base library, outside the renv project library) are
  excluded from both `missing_in_description` and `missing_in_lock`, and
  so are never added by `auto_fix`. The post-fix re-check applies the
  same exclusion. These packages are available at runtime via
  `external.libraries` and are pinned by the image digest in the
  Dockerfile `FROM` line, so recording them in `renv.lock` is redundant.
  Requires Docker to be available and the image to be built. Default:
  FALSE.

- image:

  Character. Docker image name to query when `skip_image_pkgs = TRUE`.
  Defaults to `basename(path)`, which matches the zzcollab
  `PACKAGE_NAME` Makefile convention.

- path:

  Character. Path to project root. Default: current directory.

## Value

Invisibly returns a list with validation results. When `auto_fix` and
`error_on_fail` are both TRUE and fixes were applied, `status_after_fix`
gives the status of the re-check. With `cleanup = TRUE` or
`fresh = TRUE`, returns the list of changes from
[`sync_packages`](https://rgt47.github.io/zzrenvcheck/reference/sync_packages.md)
instead. A project without a `DESCRIPTION` file yields `status = "fail"`
with `reason = "missing_description"`, and signals a
`zzrenvcheck_validation_failure` when `error_on_fail` is TRUE.

## Details

This complements, rather than replaces, renv. renv confirms the lockfile
matches the *installed* library; `check_packages()` confirms the code,
DESCRIPTION, and lockfile all *agree*. It is declaration-only: it reads
source files and the two manifests and never inspects an installed
library, so it runs without a container or an installed environment (for
example on the host or in CI, while the container holds the real
packages).

## Auto-fix and installed versions

The check itself never inspects an installed library. When
`auto_fix = TRUE` adds a package to `renv.lock` (without `transitive`),
it records the version installed in the current library, with its
source, so the lockfile matches the environment the code was run in. If
the package is not installed, it records the current CRAN version and
says so. Run the auto-fix in the environment whose versions should be
locked (for example inside the project container).

## Examples

``` r
if (FALSE) { # \dontrun{
# Basic validation
check_packages()

# Auto-fix missing packages
check_packages(auto_fix = TRUE)

# Cleanup mode: sync to code (remove unused, add missing)
check_packages(cleanup = TRUE)

# Non-strict mode (skip tests and vignettes)
check_packages(strict = FALSE)
} # }
```
