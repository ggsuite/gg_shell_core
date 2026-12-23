<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Describe an app shell with one tree

## Motivation

- What a header, its buttons and a help line show depends on where the user
  is. In a large app the code that decides it grows with every screen
- Texts, undo, search and tests are usually built next to it, each with a
  model of its own

## Strategy

- Describe the whole surface in one tree: places, texts, controls, and what
  each place needs from the shell
- Derive everything else from the tree, and keep it free of any user
  interface
- Make the schema of the tree a public API with constants, functions and a
  check, since everybody who builds an app writes such trees

## Places rent slots

- Nine slots, from the corner buttons to the help. The active places are asked
  one after the other, the most specific first
- What holds for a kind of place is said once, as a rule. A dialog has cancel
  and confirm without saying so
- A view can rent a slot while it runs, e.g. to offer a stop button

## Commands have an answer

- `Shell` navigates, runs actions, sets values and undoes. Each command
  answers whether it was carried out, and if not, why
- An action runs only where it is offered, and a value is checked against its
  control. This holds for a tap and for a script alike
- Changes belong to the history of the place that owns the data

## Workflows

- A workflow is a place with steps. A step reports whether it is complete and
  can say what keeps the user from going on
- A child workflow lies over the step it was started from. Cancel takes back
  all it has changed, confirm makes it a single step in the history below

## Texts in any language

- A text of an app can have any language, and is found by the search in all
  languages of the user
- What the shell says itself has ids. `ShellTexts` adds languages to them, and
  a check names what a language lacks

## Control from outside

- `ShellSupply` offers position, screen and commands as a scope of a supply
  chain, and tells when everything has settled
- `ShellRemote` uses it. A script goes through an app without touching a
  widget, and sees what the user would see

```mermaid
flowchart LR
  T[(UI tree)] --> S[Shell]
  S -- commands --> T
  S --> C[ShellSupply] <--> R[ShellRemote]
```

## Without a router

- The position is part of the tree, and `UiPosition` reads it. How it changes
  is left to an implementation
- `TreeNavigation` is the simplest one. It is enough for tests and scripts

## Open Points

- The settings live in the tree, but nothing saves them
- The search has no index and walks the whole tree
- Search hits are not yet part of the screen that the outside reads
