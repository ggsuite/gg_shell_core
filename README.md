<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# gg_shell_core

[![pub package](https://img.shields.io/pub/v/gg_shell_core.svg)](https://pub.dev/packages/gg_shell_core)

The core of an app shell without Flutter: one tree describes all places, texts
and controls; workflows, undo, help, search and control from outside.

## Motivation

In a large app the corner buttons, the title, the toolbar and the help text
depend on where the user is. Decided in one place, that becomes a long chain
of conditions that grows with every screen. Here each place says for itself
what it needs, in one tree that describes the whole surface.

The same tree carries the texts in all languages, the controls with the
values they accept, and the settings. So an app can be searched, undone,
checked and operated from outside without extra work. All of that is plain
Dart: it runs in a test, on a server or below any user interface.

## Installation

```bash
dart pub add gg_shell_core
```

## Usage

Describe an app, go to a place, and change a value the way a user would:

```dart
// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';

void main() {
  // One tree describes the places, their texts and their controls
  final garden = Ui.app(
    'garden',
    label: text('Garden', de: 'Garten'),
    view: 'start',
    children: [
      Ui.page(
        'beds',
        label: text('Beds', de: 'Beete'),
        undo: true,
        values: {'water': 30},
        children: [
          Ui.number(
            'water',
            label: text('Water', de: 'Wasser'),
            value: '#water',
            min: 0,
            max: 100,
          ),
        ],
      ),
    ],
  );

  final shell = Shell(
    tree: garden,
    navigation: TreeNavigation(garden),
    actions: coreActionsOf(const ShellTexts()),
    languages: ['de'],
  );
  final water = garden.childByPath('/beds/water');

  shell.navigate('/beds');
  print(ShellReader(shell).slots['title']);

  shell.setValue(water, 50);
  print(UiValue(water).value);

  shell.undo();
  print(UiValue(water).value);

  // Refused commands say why
  print(shell.textOf(shell.setValue(water, 500).reason));
}
```

It prints:

```text
Beete
50
30
Dieser Wert ist hier nicht erlaubt.
```

## Limitations

- It draws nothing and knows no router. `TreeNavigation` opens places
  without one, which is enough for tests and scripts
- The settings live in the tree and are not saved. Doing so is up to the app
- The shell does not notice when an app replaces settings as a whole, e.g. to
  open another document. Call `Shell.clearHistory` with the node afterwards, or
  undo changes the new document. It empties whole histories, not single steps
- A stored value is replaced only by one of the same kind. `Shell.setValue`
  refuses a text over an own number and says so. Reset the value first, by
  setting null
- The search walks the whole tree. Many thousand nodes would need an index
- It ships its own texts in English, German and French. Add others with
  `ShellTexts`

## Documentation

- [API reference](https://pub.dev/documentation/gg_shell_core/latest/)
- [Changelog](CHANGELOG.md)

## How it works

| Part         | What it holds                                                 |
| ------------ | ------------------------------------------------------------- |
| `Ui`         | functions that describe apps, places, workflows and controls  |
| `UiKey`      | the schema of the tree: every key as a constant               |
| `UiCheck`    | finds missing texts, unknown actions and values nobody owns   |
| `Shell`      | the commands: navigate, run an action, set a value, undo      |
| `ShellReader` | what the shell shows: its slots, the active places and elements |
| `UiFlow`     | the steps of a workflow and their status                      |
| `searchTree` | finds places and controls in all languages of the user        |
| `ShellSupply` | the interface to the outside, as a scope of a supply chain   |
| `ShellRemote` | operates a shell through that interface                      |

A place rents slots of the shell: the corner buttons, icon, title, subtitle,
toolbar, search and help. The active places are asked one after the other, the
most specific first. The first one that has something for a slot gets it.

The search field is closed until the user opens it. A place that is mostly
searched rents it with `searchIsOpen: true`; the field is then there with the
place, without taking the focus.

## Status

New. The API is used by few apps so far. Breaking changes come with a new
major version.

## License

MIT — see [LICENSE](LICENSE).
