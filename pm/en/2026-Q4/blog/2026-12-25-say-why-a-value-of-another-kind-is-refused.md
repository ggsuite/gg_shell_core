<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Say why a value of another kind is refused

## Motivation

- Every command of the shell answers whether it was carried out, and if not,
  why. A tap and a script rely on it alike
- One case was missing. A choice can offer numbers and a text, e.g. 1, 2 and
  "off". With an own 2 stored, setting "off" passed all checks and then threw,
  because a tree replaces a value only by one of the same kind
- A script got an exception instead of an answer, and could not know what helps

## Strategy

- Find the case in the check, before anything is changed
- Give it a reason of its own. "This value is not allowed here" would be wrong:
  it is allowed after a reset
- Change nothing about which values can be stored

## UiRefusal.otherKind

```dart
shell.setValue(rain, 2);
final result = shell.setValue(rain, 'off');
print(shell.textOf(result.reason));
// The stored value is of another kind. Reset it first.

shell.setValue(rain, null);
shell.setValue(rain, 'off'); // Taken
```

- The tree stays as it is, and nothing goes into the history
- Only the own value counts. A value that is inherited is not replaced, so a
  value of another kind can be set above it, as before
- The control is asked first. What it does not take is `notAllowed`, whatever is
  stored

## The text

- `ShellText.valueOfOtherKind` is shipped in English, German and French
- An app that adds a language has one text more to translate.
  `ShellTexts.missing` names it. Until then the next language of the user is
  shown

## Dependency updates

- `gg_json` 4.4.0 tells the kinds of values apart with `jsonKindOf`, and takes
  any list over a list
- `gg_tree_undo` 1.0.1 brings lists back in a way they can be written again

## Open Points

- The shell does not reset a value by itself. The step would be invisible to
  the user, and the inherited value would show for a moment
- A `switch` over all values of `UiRefusal` or `ShellText` has one case more to
  handle
