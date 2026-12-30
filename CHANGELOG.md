# Changelog

## 1.5.0 - 2026-12-30

### Added

- Add the slots `menu` and `menuGlobal`: groups of actions
- Add `ShellAction.children` for a second menu, and `isDestructive` without a
question
- Add `searchIsPinned` and `searchCount`. Escape clears a pinned field first
- Add `inPlace` for dialogs and child workflows that do not move
- Add `ShellText.menu` and `ShellText.clearSearch`. A `switch` over all values
has two cases more

## 1.4.0 - 2026-12-27

### Added

- Add pages from below: `Ui.sheet` covers only the place it hangs on
- Add flows over any page: `Shell.openFlow` with a start and a result
- Add a page with all steps of a workflow: `StepsPage`, `Shell.openStep` and
`Shell.lockOf`
- Add `Shell.back`, which goes back one level like the back button of a phone
- Add `ShellText.stepLocked`, `stepOf`, `stepsDone`, `allSteps` and
`allStepsHelp`

### Changed

- Close an overlay or a sheet when the flow it starts with is left

## 1.3.0 - 2026-12-25

### Changed

- Refuse a value of another kind with a reason: `Shell.setValue` answers instead
of throwing when the own value is of another kind
- Add `UiRefusal.otherKind`, and `ShellText.valueOfOtherKind` in English, German
and French. A `switch` over all values of these enums has one case more

## 1.2.0 - 2026-12-25

### Added

- Let a place open the search field by default
- Add Shell.openSearch for views that rent the search while shown

## 1.1.0 - 2026-12-24

### Added

- Add a way to empty the undo history

## 1.0.0 - 2026-12-23

### Added

- Add the initial version

### Changed

- Describe and operate an app shell with one tree
