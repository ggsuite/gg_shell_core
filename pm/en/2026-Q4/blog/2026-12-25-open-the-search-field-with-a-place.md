<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Open the search field with a place

## Motivation

- A place rents the search field, but the field always started closed. A place
  that is mostly a long list asks for one tap more than needed
- Only the place knows whether searching is the usual way in

## Strategy

- Let the tenant say it, in the tree beside the hint: it is a part of what the
  place rents
- Closed stays the default, so nothing changes for the places there are

## `searchIsOpen`

```dart
rents: rent(search: 'names', searchHint: 'Find a name', searchIsOpen: true),
```

- The field opens as soon as the place becomes the tenant of the search. The
  text of a link stays in it
- The user can close it. It stays closed while the user moves on within the same
  tenant, and is open again when the place is opened the next time
- Where another place takes over the search, a running one ends as before, and
  the new tenant decides again

## The focus

- `Shell.searchTakesFocus` tells a look whether the field takes the focus. One
  the user has opened does, one that is open because of its place does not: on a
  phone the keyboard would cover what the place shows
- `ShellReader` hands it over as `takesFocus` of the slot `search`

## Open Points

- Escape closes the field first and leaves the place with the second press, like
  every search
- The choice of the user is not saved
- What a mounted view rents while its place stays open does not open the field by
  itself. Such a view calls `Shell.openSearch`, which gives no focus either
