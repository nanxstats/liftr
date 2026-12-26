with_mock_docker <- function(code) {
  tmp <- tempfile("liftr_docker_")
  bin_dir <- file.path(tmp, "bin")
  dir.create(bin_dir, recursive = TRUE)

  if (.Platform$OS.type == "windows") {
    docker_bin <- file.path(bin_dir, "docker.bat")
    writeLines("@echo off", docker_bin)
  } else {
    docker_bin <- file.path(bin_dir, "docker")
    writeLines("#!/bin/sh", docker_bin)
    Sys.chmod(docker_bin, "0755")
  }

  old_path <- Sys.getenv("PATH")
  on.exit(
    {
      Sys.setenv(PATH = old_path)
      unlink(tmp, recursive = TRUE)
    },
    add = TRUE
  )

  Sys.setenv(PATH = paste(bin_dir, old_path, sep = .Platform$path.sep))
  force(code)
}

test_that("render_docker quotes Dockerfile directory path when it contains spaces", {
  tmp <- tempfile("liftr_space_")
  doc_dir <- file.path(tmp, "dir with space")
  dir.create(doc_dir, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)

  example_rmd <- system.file("examples/liftr-minimal.Rmd", package = "liftr")
  rmd <- file.path(doc_dir, "liftr-minimal.Rmd")
  expect_true(file.copy(example_rmd, rmd))

  lift(rmd)
  dockerfile_path <- file.path(doc_dir, "Dockerfile")
  expect_true(file.exists(dockerfile_path))

  res <- with_mock_docker(render_docker(rmd, dry_run = TRUE))
  expected_dir <- dirname(normalizePath(dockerfile_path))

  expect_true(grepl(paste0('"', expected_dir, '"'), res$docker_build_cmd, fixed = TRUE))
  expect_true(grepl(paste0('"', expected_dir, ':/liftrroot/"'), res$docker_run_cmd, fixed = TRUE))
})
