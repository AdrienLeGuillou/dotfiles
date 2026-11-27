# List the R packages that the given projects need and that the current R
# library paths do not have, excluding the local packages of the workspace.
#
# Usage (from the workspace root, inside the pixi environment):
#   pixi run Rscript <skill>/scripts/missing_deps.R [--suggests] <project dir>...
#
# A project with a DESCRIPTION file is read as a package (Depends, Imports,
# LinkingTo, and Suggests with --suggests). Any other project is scanned with
# renv::dependencies(), as workflow projects such as EpiModelHIV-Template are
# not packages.
#
# Prints one line per missing package: "<package>\t<needed by>"

args <- commandArgs(trailingOnly = TRUE)
suggests <- "--suggests" %in% args
dirs <- setdiff(args, "--suggests")
if (length(dirs) == 0) stop("Give at least one project directory.")

base_pkgs <- c(
  "R", "base", "compiler", "datasets", "graphics", "grDevices", "grid",
  "methods", "parallel", "splines", "stats", "stats4", "tcltk", "tools",
  "utils"
)

parse_field <- function(x) {
  if (is.na(x) || !nzchar(x)) return(character(0))
  x <- trimws(strsplit(gsub("\\s+", " ", x), ",")[[1]])
  x <- sub("\\s*\\(.*\\)$", "", x)
  x[nzchar(x)]
}

desc_pkg <- function(dir) {
  f <- file.path(dir, "DESCRIPTION")
  if (file.exists(f)) unname(read.dcf(f, fields = "Package")[1, 1]) else NA_character_
}

# The workspace's own packages: they come from the local checkouts, never
# from pixi or CRAN
local_pkgs <- vapply(
  list.dirs(".", recursive = FALSE), desc_pkg, character(1)
)
local_pkgs <- local_pkgs[!is.na(local_pkgs)]

needs <- list()
for (d in dirs) {
  f <- file.path(d, "DESCRIPTION")
  if (file.exists(f)) {
    fields <- c("Depends", "Imports", "LinkingTo", if (suggests) "Suggests")
    dcf <- read.dcf(f, fields = fields)
    pkgs <- unlist(lapply(dcf[1, ], parse_field))
  } else {
    pkgs <- unique(renv::dependencies(d, quiet = TRUE, dev = suggests)$Package)
  }
  for (p in pkgs) needs[[p]] <- c(needs[[p]], basename(normalizePath(d)))
}

installed <- rownames(installed.packages())
missing <- setdiff(names(needs), c(base_pkgs, local_pkgs, installed))
for (p in sort(missing)) {
  cat(p, "\t", paste(unique(needs[[p]]), collapse = ", "), "\n", sep = "")
}
