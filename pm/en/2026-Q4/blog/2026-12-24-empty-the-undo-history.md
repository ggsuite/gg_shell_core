<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Empty the undo history when another document is opened

## Motivation

- The shell keeps the settings of an app in its tree and one history of
  changes per place. That works as long as the settings belong to the same
  document
- An app that opens another document replaces the settings of a node as a
  whole. The shell kept the old steps, and `undo()` wrote a value of the
  previous document into the new one
- Redo had the same problem, and so had cancelling a dialog that was open
  while the document changed
- There was no way for the app to drop these steps

## Strategy

- Show the problem first: tests for undo, redo and cancelling failed before
  anything was changed
- Let the app say when its data were replaced. The shell sees changes of the
  tree, but cannot tell a new document from a large change
- Name the node that was replaced, not the place that keeps the history. The
  app knows the first one, the shell finds the second one
- Empty whole histories instead of picking single steps. A step can touch
  several nodes, and half of a step is hard to explain to a user

## Shell.clearHistory

An app calls it right after it has replaced the data:

```dart
document.set<Json>('./#values', loaded, extend: true);
shell.clearHistory(document);
```

It empties undo and redo of every place that can hold changes of these data:

- the node itself and all places below it
- the next place above it that keeps a history
- all open dialogs and child workflows, since they collect every change while
  they are open

The values stay as they are, and other places keep their histories. The root
of the tree stands for all places. `canUndo` and `canRedo` follow at once, in
the shell and in its supply chain scope, if the app listens to
`onStateChange` as it does for undo.

## Replacing data within an action

- An action may open a document itself, for example when a dialog is
  confirmed. Then the change is still being recorded when the history is
  emptied
- So `clearHistory` keeps the running change out of the history, too.
  Otherwise the exchange of the document would be the first step to undo
- The change after it is recorded as usual

## Open Points

- Changes of other data are forgotten when they are in the same history.
  Dropping single steps would need more knowledge about steps in
  `gg_tree_undo`
- After a call, cancelling an open dialog takes back only what was changed
  since then
- A step that changed several places is kept where its first change belongs.
  If such steps are common, clear the history of the whole tree
