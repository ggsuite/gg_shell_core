<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Let a page rent a menu

## Motivation

- A place could put its actions into a toolbar only. With many of them the
  header is full, and nothing says which belong together
- A place that is all about searching wants its field to stay, and to say how
  much it has found
- A dialog always moved in. A page that only goes into a mode, e.g. to remove
  several things at once, should stay where it is

## Strategy

- Add slots and options, and change none there are: every place looks as before
- Make the entries of a menu ordinary actions. They already know why they are
  not possible, whether they are on, and what they ask first
- Make a mode an ordinary flow. It already takes back what was changed, or keeps
  it as one step

## The menu

- `rent(menu: …)` takes groups of ids. `menuGlobal` holds the groups that are
  there on many places. A place leaves them out with an empty list
- `ShellAction.children` are the actions of a second menu. They are offered
  where their parent is, as long as that one is not blocked
- `isDestructive` marks an action that destroys something without a question,
  e.g. because it can be undone
- `UiCheck` finds unknown ids in a menu as well, and `ShellReader` leaves empty
  groups out

## The search

- `searchIsPinned` keeps the field open while the place is shown. Closing it only
  clears the text
- The escape key clears the text first. With an empty field it leaves the place,
  so nobody is locked in. `Shell.currentQuery` tells the shell what is typed
- `searchCount` is a text in several languages, mostly rented by a running view
- The action `search` is left out of toolbar and menu where the field is pinned

## Flows without a move

```dart
Ui.dialog('tidy', label: 'Tidy up', inPlace: true, showsBehind: true),
```

- `inPlace` is a new value of `transition`. Together with `showsBehind` the page
  below stays in use, and what is changed there belongs to the flow
- The corner buttons need nothing new: cancel and confirm are the defaults of a
  flow

## Open Points

- A second menu has no groups, and its actions have no children
- `ShellText.menu` and `ShellText.clearSearch` are new. A host with other
  languages than English, German and French translates them
