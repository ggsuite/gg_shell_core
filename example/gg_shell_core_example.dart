#!/usr/bin/env dart

// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

// ignore_for_file: avoid_print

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
