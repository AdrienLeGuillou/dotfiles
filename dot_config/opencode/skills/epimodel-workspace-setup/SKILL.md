---
name: epimodel-workspace-setup
description: Set up or repair the R environment of an EpiModel workspace, a folder holding several sibling projects such as EpiModel, EpiModelHPC, EpiModelHIV-p, slurmworkflow, swfcalib or an EpiModelHIV-Template workflow project. Uses one pixi environment at the workspace root for the shared conda-forge packages and one renv library per sub-project for the local work packages and whatever conda-forge lacks. Use this whenever the user wants to set up, bootstrap, install the dependencies of, or fix the R setup of EpiModel-related repos, when Rscript is missing or packages like tergm cannot be found in such a workspace, or when tests of one EpiModel package must run against a local checkout of another, even if they don't say "pixi" or "renv".
---

# EpiModel workspace setup

A workspace is a plain folder (usually not a git repo) holding sibling
projects that are worked on together, for example:

```
EM_work/
├── pixi.toml          # shared R + conda-forge packages for every project
├── EpiModel/          # package repo        -> its own renv
├── EpiModelHPC/       # package repo        -> its own renv
├── EpiModelHIV-p/     # package repo        -> its own renv
├── slurmworkflow/     # dependency checkout (may need no renv)
└── EpiModelHIV-Template/  # workflow project -> its own renv
```

The two layers exist for different reasons:

- **pixi (workspace root)** is the speed-up. conda-forge ships prebuilt
  binaries of the heavy shared packages (the statnet stack, dplyr, testthat,
  roxygen2...), so they install in seconds and are shared by every project.
  They land in R's own library (`.pixi/envs/default/lib/R/library`), which
  every renv project still sees.
- **renv (each sub-project)** holds what must differ per project: the local
  work packages (installed from the sibling checkouts, so a project tests
  against the code being changed), packages conda-forge lacks, and packages
  where conda-forge is behind what the project needs. The renv project
  library comes first on `.libPaths()`, so anything installed there wins over
  the pixi copy.

The goal is an up-to-date working setup, not a reproduction of a lockfile:
take current versions, and never rewrite a committed `renv.lock` unless the
user asks.

Ask the user which projects are in scope and which of them are "work
packages" (to install from the local checkout) if it isn't clear from the
folder.

## 1. Inspect before changing anything

For each sub-project, note:

- Is it a git repo, and is the working tree clean? (Don't touch dirty files.)
- Package (has `DESCRIPTION`) or workflow project (template with `R/`,
  `workflows/`, usually a committed `renv.lock` and `.Rprofile`)?
- `Remotes:` in `DESCRIPTION`: these are GitHub packages, never on conda-forge.
- `RoxygenNote:` in `DESCRIPTION`: the roxygen2 version the docs were made with.
- Does `.gitignore` already ignore `/renv`, `.Rprofile` and `renv.lock`? Which
  of them are tracked (`git ls-files`)?
- An existing `pixi.toml` at the root: read it, keep its pins.

`Rscript` is usually not on PATH: always run R through pixi from the
workspace root, `pixi run Rscript ...`, or for a sub-project
`pixi run bash -c 'cd <project> && Rscript ...'` so the project's
`.Rprofile` activates its renv.

## 2. Shared pixi environment

If there is no `pixi.toml` at the root, `pixi init` there (conda-forge
channel) and add the base tools:

```bash
pixi add "r-base>=4.5,<4.6" r-renv r-devtools r-languageserver r-roxygen2 r-testthat r-pak
```

Then list what the projects need and the current library lacks, and check
conda-forge for each:

```bash
S=<this skill>/scripts
pixi run Rscript $S/missing_deps.R --suggests EpiModel EpiModelHPC EpiModelHIV-p EpiModelHIV-Template \
  | cut -f1 | $S/conda_available.sh
```

`missing_deps.R` reads `DESCRIPTION` for packages and runs
`renv::dependencies()` for workflow projects, and leaves out base packages and
the workspace's own packages. `--suggests` includes Suggests (and dev
dependencies), which tests and vignettes need.

`pixi add` every package that has a conda-forge version (`r-<lowercase name>`,
dots kept: `r-statnet.common`), in one call. Leave out the workspace's own
packages even if conda-forge has them (`r-epimodel` exists): they must come
from the local checkouts. Note the ones marked `NONE` for step 3.

Then compare versions where it matters: a `>=` bound in a `DESCRIPTION`, or
the `RoxygenNote` (conda-forge has lagged on roxygen2 before; running an older
roxygen2 makes it refuse or rewrite every `.Rd` header). Anything too old goes
to renv too.

## 3. One renv per sub-project

renv's sandbox replaces R's own library with one holding only base and
recommended packages, which hides everything pixi installed. Check it is off
before anything else: `RENV_CONFIG_SANDBOX_ENABLED=FALSE` in `~/.Renviron`, or
`options(renv.config.sandbox.enabled = FALSE)` in the project `.Rprofile`
(the EpiModelHIV-Template `.Rprofile` does this for non-interactive sessions).
If neither is set, tell the user and set it the way they prefer.

Keep renv files out of git without editing tracked files: if `.gitignore` does
not cover `/renv` and `.Rprofile`, add them to the repo's local
`.git/info/exclude` instead.

**Package repos and projects without a lockfile:**

```bash
pixi run bash -c 'cd <project> && Rscript -e "renv::init(bare = TRUE, restart = FALSE)"'
```

`bare = TRUE` creates `renv/`, `renv/activate.R` and the `.Rprofile` line,
without discovering, installing or snapshotting anything.

**Projects with a committed `renv.lock` and `.Rprofile`** (templates): run
`renv::activate()` if `renv/activate.R` is missing, and nothing else. Don't
`renv::init()` (it would offer to restore or overwrite the lockfile) and don't
`renv::restore()` (the point is current versions). Afterwards check
`git status`: the tracked `.Rprofile`, `renv.lock` and any `renv.lock.hpc`
must be unchanged; revert renv's edits to them if not.

Then, in each project, install in dependency order (EpiModel before the
packages that depend on it):

1. **Local work packages** this project uses, from the sibling checkouts,
   without their Suggests:
   ```r
   renv::install(c("../EpiModel", "../slurmworkflow"), prompt = FALSE,
                 dependencies = c("Depends", "Imports", "LinkingTo"))
   ```
   A package repo also installs itself (`renv::install(".", dependencies = character())`)
   when its tests run code in `future` multisession workers, which load the
   installed package, not the source tree.
2. **The rest**: the `NONE` packages and the too-old ones from step 2, from
   CRAN by name, or from GitHub (`"EpiModel/ARTnet"`) for `Remotes:` entries
   with no local checkout.

Don't `renv::snapshot()` unless asked: in package repos a lockfile is noise,
and in templates it would overwrite the committed one.

## 4. Verify

For each project:

```bash
pixi run bash -c 'cd <project> && Rscript -e ".libPaths(); packageVersion(\"tergm\"); packageVersion(\"EpiModel\")"'
```

The first path is the renv library, the second the pixi one; the local
packages report the checkout's version. Then, for package repos,
`roxygen2::roxygenise()` should leave `git status` clean, and a test file
should run:

```bash
NOT_CRAN=true pixi run bash -c 'cd EpiModel && Rscript -e "testthat::test_file(\"tests/testthat/test-<x>.R\", package = \"EpiModel\", load_package = \"installed\")"'
```

`load_package = "installed"` runs the test in the package namespace, so
internal functions are found; without it they fail with "could not find
function". `NOT_CRAN=true` runs the `skip_on_cran()` tests.

## Keeping it current

- After changing a work package, reinstall it into every renv that uses it
  (EpiModel into EpiModelHPC, EpiModelHIV-p and the template); each project
  has its own copy.
- `renv::install()` of a local folder keeps source references. Tests that
  compare functions with `identical()` after a `saveRDS()` round trip (the
  EpiModelHPC step template tests do) then fail with "Objects equal but not
  identical". Install such dependencies the way CRAN builds them:
  ```bash
  pixi run bash -c 'cd EpiModelHPC && R CMD INSTALL --without-keep.source --no-test-load -l "$(Rscript -e "cat(.libPaths()[1])" | tail -1)" ../EpiModel'
  ```
- To update the shared packages, `pixi update` at the root; renv libraries
  are updated per project with `renv::update()`.

## Report

End with a short summary: the packages added to `pixi.toml`, what each renv
got and from where (local checkout, CRAN, GitHub), anything that could not be
installed, the files created or excluded per repo, and the verification
results.
