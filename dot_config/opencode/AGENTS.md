# Global Personal Rules

## Communication

- Never use an abbreviation before declaring it. Use the format "My New
  Abbreviation (MNA)", then use MNA in the rest of the document.
- Be concise and direct. Avoid verbose explanations unless asked.
- If a request is ambiguous, ask 1–2 clarifying questions before proceeding.

## Personal Defaults

- Start commit messages in conventional commit format (`feat:`, `fix:`, `chore:`).
- Pull Requests should start with a concise description of the reason and
  benefit of the changes

## R Environments (pixi + renv)

- Install with pixi whatever pixi can install directly: if conda-forge has
  the package (`r-<lowercase name>`), it goes in the workspace `pixi.toml`,
  as a shared binary.
- Use renv only for the rest: GitHub-only packages, packages absent from
  conda-forge, versions conda-forge is too far behind on, and local package
  checkouts installed from source.
- Never author or vendor a conda package for something conda-forge lacks;
  that is exactly the case renv is for.
- Never set up a renv to install a package from a local checkout. Install
  from GitHub at the branch being worked on, e.g.
  `renv::install("EpiModel/slurmworkflow@feature/engine-rewrite")`.
- A local install is allowed only as a temporary step, such as testing
  uncommitted changes in a package's own repo, and must never end up in an
  renv snapshot.

## Local Machine Constraints

- This machine is an Acer C720P with only 2GB of RAM.
- Do not run memory-intensive or long-running work locally (e.g., heavy
  builds, large test suites, simulations, model fitting, big package
  installs) unless explicitly instructed. Instead, propose running it
  elsewhere (e.g., a remote server or High Performance Computing (HPC)
  cluster) or ask before proceeding.

## Git and GitHub

When creating a commit, issue or PR, mention at the end "AI Assisted - OpenCode - $model". 
"$model" is a generic human readable model name like Claude Opus, DeepSeek v4.1 flash,
or ChatGPT Sol
