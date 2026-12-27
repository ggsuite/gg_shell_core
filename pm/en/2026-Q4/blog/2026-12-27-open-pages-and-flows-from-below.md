<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Open pages and flows from below

## Motivation

- Two things came from below so far: a dialog, whose left button takes every
  change back, and an overlay, which covers the whole screen. A page of tools
  fits neither. It keeps what is changed, and what is beside it stays in use
- A child workflow belonged to the one place it hung on. Needed at five places,
  it had to be there five times, and it could not hand anything back
- A workflow showed how far the user is, but led only to steps the user had seen

## Strategy

- Try what there is first. An overlay has nearly all of it: an address, a button
  that only closes it, a page it starts with. What it lacked was a limit
- So there is one new thing, a sheet: a region that lies over the place it hangs
  on, and nothing else
- Build the other two on it. The page with all steps is a sheet over the
  workflow, a flow for several places lies in a sheet above them

## Sheets

- `Ui.sheet` describes one. Its first page rents the button that closes it, the
  others lead back to the first one
- `UiNode.covers` is the only rule: a sheet covers what belongs to its place, an
  overlay covers all the rest. Navigation, the visible places and the order of
  the slots ask it
- Whoever opens a covered place closes the sheet. One whose place was left is
  closed as well, else it would be there again when the user comes back

## Flows over any page

- `Shell.openFlow` remembers which page every region shows, opens the flow and
  goes back to exactly that, a sheet it had to close included
- `start` and `result` live beside the flow in the tree, so an action reads them
  like everything else, and code outside sees them
- `onResult` is called while the flow is still open. What it changes is one step
  of undo together with the changes of the flow, and cancelling the workflow
  below takes that back, too

## All steps

- `StepsPage` adds the page. Its label is a text of the shell, so an app has
  nothing to translate
- A step is locked by the first one before it that cannot be left. The step where
  something is missing stays open, and so does the current one
- The search finds the steps, not the page listing them

## Back

- `Shell.back` does what the left corner button does. At the start of the app
  that button may mean something else, e.g. open a menu. There it returns false,
  and the system decides

## What to know when upgrading

- `ShellText` has five values more: `stepLocked`, `stepOf`, `stepsDone`,
  `allSteps`, `allStepsHelp`. An app with a language of its own has to add them

## Open Points

- Who has opened a flow is not saved. After a restart the flow is there again,
  but its result reaches nobody
