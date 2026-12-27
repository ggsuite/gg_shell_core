# Changelog

## Unreleased

### Added

- Add pages from below and flows over any page

Ui.sheet covers only the place it hangs on
Shell.openFlow opens a child workflow with a start and takes its result
StepsPage lists all steps, Shell.openStep goes to any of them
Shell.back goes back one level as the back button of a phone does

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
