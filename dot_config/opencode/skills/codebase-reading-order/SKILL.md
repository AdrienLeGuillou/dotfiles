---
name: codebase-reading-order
description: Plan the order in which to read a codebase to understand it in depth, big picture first, then details, as a guided reading path through its docs, files and functions. Use this whenever the user asks where to start reading a codebase, package, repo or project, in what order to go through or review its code, how to get into, learn or understand it in depth, or wants a guided tour, reading plan or onboarding path, even if they don't say "reading order". Not for explaining what one function does, nor for reviewing code quality.
---

# Codebase reading order

Give the user a path through a codebase that goes from the big picture down to
the details, so that each file they open makes sense given what they have
already read. The guide says where to look and in which order; it doesn't
explain the code itself, because the user wants to read the code.

The user likes to start with the big picture and then go through the details.
If they ask for another order (bottom-up, one feature end to end), follow
theirs.

## 1. Survey the codebase

Build just enough of a map to order the reading, without reading every line.
If the code was already read earlier in the conversation, reuse that.

- The README, and any design or developer docs (`docs/`, `dev/`,
  `ARCHITECTURE.md`, vignettes, design notes).
- The public entry points: exports (`NAMESPACE`, `__init__.py`, `index.ts`),
  `main`, the CLI, the request handlers.
- The file list with sizes, and the tests' layout.
- The call graph from the entry points: grep for the definitions and their
  callers, enough to know which function calls which.

## 2. Find the spine

Find the one or two functions that drive everything, and the data structure
they pass around: a main loop, a step function, a request lifecycle or a
pipeline's stages, carrying a state, a config or a request. The rest of the
reading order hangs off them, so name them explicitly in the guide.

A library with no main loop has as its spine its main public functions and its
core data type.

## 3. Order the reading in rounds

Each round goes one level deeper. Adapt them to the codebase: merge rounds for
a small one, split a round for a large one.

1. **What it does and how it moves, without code.** The README, then the
   design docs, then a hands-on run of the smallest example, one step at a time
   if the code allows it, looking at the state or outputs after each step.
   Seeing the state change makes the spine easy to follow later. If there are
   no design docs, say so and use the README and one end-to-end test instead.
2. **The spine, top-down.** The inputs first (config objects, data types),
   because they define the vocabulary; then the entry point; then the functions
   it calls, in call order. At this level, tell the user which deep functions
   to treat as black boxes and what to assume they return.
3. **The periphery.** Adapters, executors, I/O, the CLI, plugins: what
   connects the core to the outside.
4. **The details.** The algorithmic core, its design doc first when there is
   one, in the order of the file's sections.

Place the tests as the spec of each file, read alongside it rather than at the
end. Point to the tests that are good small examples of a function, and to the
end-to-end tests that show the guarantees.

## 4. Write the guide

Answer in the chat, concisely:

- One opening sentence on the overall approach.
- A bold heading per round that says what the user gets from it.
- Numbered items: a `path` (or `path:line`), the functions to read in order,
  and a few words on what to look for. Say what can be skimmed.
- A short paragraph on the tests.

Write it to a file (e.g. `dev/reading_order.md`) only if the user asks.

## Example

For an R calibration package whose spine is `truing_step()` (gather the
pending batch, process it, plan the next):

> **2. The controller's main path, read top-down**
> 1. `R/config.R`: what goes in (`truing_par`, `truing_target`,
>    `truing_wave`, `truing_config`), and how `derive_jobs()` groups targets.
> 2. `R/controller.R`: `truing_init()` then `truing_step()`, the backbone:
>    gather, then process, then plan. Skim the helpers at the bottom.
> 3. `R/plan_batch.R`: `plan_next()`, `start_wave()` (the windows) and
>    `make_batch()` (what an executor receives).
> 4. `R/process_batch.R`: `process_confirmation()`, then `process_wave()`,
>    then `solve_1d_job()` and `solve_block_job()`. At this level, treat the
>    `fit_*()` calls as black boxes that return a status and a root.
