# Messages report what was actually found and give advice that works.

# Collect the messages a call emits (cli writes through message()).
collect_messages <- function(expr) {
  msgs <- character(0)
  withCallingHandlers(
    expr,
    message = function(m) {
      msgs <<- c(msgs, conditionMessage(m))
      invokeRestart('muffleMessage')
    }
  )
  paste(msgs, collapse = '\n')
}

# A compendium: DESCRIPTION declares jsonlite; analysis/ alone uses yaml;
# renv.lock records neither.
local({
  d <- tempfile('msg')
  dir.create(file.path(d, 'R'), recursive = TRUE)
  dir.create(file.path(d, 'analysis'))
  writeLines(c('Package: msgfx', 'Version: 0.1.0', 'Imports: jsonlite'),
             file.path(d, 'DESCRIPTION'))
  writeLines('f <- function() jsonlite::toJSON(1)', file.path(d, 'R', 'a.R'))
  writeLines('yaml::as.yaml(1)', file.path(d, 'analysis', 'b.R'))
  writeLines('{"R":{"Version":"4.4.0"},"Packages":{}}',
             file.path(d, 'renv.lock'))
  on.exit(unlink(d, recursive = TRUE), add = TRUE)

  out <- collect_messages(
    check_packages(path = d, strict = FALSE, versions = FALSE,
                   error_on_fail = FALSE)
  )
  expect_true(grepl('2 packages not in renv.lock', out, fixed = TRUE),
              info = 'the header counts every package missing from the lock')
  expect_true(grepl('1 declared in DESCRIPTION: jsonlite', out, fixed = TRUE),
              info = 'a declared package is reported as declared')
  expect_true(grepl('1 used in code only: yaml', out, fixed = TRUE),
              info = 'a code-only package is not called "in DESCRIPTION"')
  expect_false(grepl('in DESCRIPTION but not in renv.lock', out, fixed = TRUE),
               info = 'the old, inaccurate header is gone')
})

# The manual fix advice no longer relies on an auto-snapshot exit hook.
local({
  out <- collect_messages(
    zzrenvcheck:::show_manual_fix_lock_instructions('yaml')
  )
  expect_true(grepl('renv::snapshot()', out, fixed = TRUE),
              info = 'advice says to snapshot explicitly')
  expect_false(grepl('Auto-snapshot', out, fixed = TRUE),
               info = 'advice does not promise an auto-snapshot on exit')
})
