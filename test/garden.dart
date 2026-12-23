// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

/// A small garden planner with everything a UI tree can hold
Tree<Json> gardenTree() => Ui.app(
  'garden',
  label: text('Garden', de: 'Garten'),
  help: text('Plan your garden.'),
  view: 'start',
  rents: rent(
    navRight: 'openTips',
    subtitle: 'Welcome',
    toolbarGlobal: ['search', 'openSettings'],
    search: 'all',
  ),
  children: [
    Ui.page(
      'beds',
      label: 'Beds',
      undo: true,
      values: {'water': 30, 'name': 'South'},
      rents: rent(
        toolbar: ['undo', 'redo', 'search'],
        searchHint: 'Find a bed',
        search: 'beds',
      ),
      children: [
        Ui.number(
          'water',
          label: text('Water', de: 'Wasser'),
          help: 'How much water',
          value: '#water',
          min: 0,
          max: 100,
          step: 5,
          unit: 'l',
        ),
        Ui.toggle('mulch', label: 'Mulch', value: '#care/mulch'),
        Ui.textField('name', label: 'Name', value: '#name', maxLength: 8),
        Ui.region(
          'bed',
          label: 'Bed',
          priority: 1,
          rents: rent(title: '{soil}: {crumbs}', crumb: false),
          children: [
            Ui.item(
              'herbs',
              label: 'Herbs',
              values: {'soil': 'sand'},
              children: [Ui.item('basil', label: 'Basil')],
            ),
            Ui.item('roses', label: 'Roses'),
          ],
        ),
        Ui.region(
          'area',
          label: 'Area',
          children: [
            Ui.page('overview', label: 'Overview', help: 'All about the bed'),
            Ui.page(
              'soil',
              label: 'Soil',
              children: [
                Ui.choice(
                  'kind',
                  label: 'Kind',
                  value: '@bed#soil',
                  options: const [
                    UiOption('sand', label: 'Sand'),
                    UiOption('clay'),
                  ],
                ),
                Ui.trigger('clear', label: 'Clear', action: 'clearBed'),
              ],
            ),
          ],
        ),
      ],
    ),
    Ui.page(
      'plan',
      label: 'Plan',
      undo: true,
      values: {'source': 'tap', 'cans': 1},
      children: [
        Ui.workflow(
          'setup',
          label: 'Setup',
          steps: [
            Ui.step(
              'source',
              label: 'Source',
              help: 'Where the water comes from',
              question: 'Which source?',
            ),
            Ui.step(
              'taps',
              label: 'Taps',
              help: 'Which taps',
              onlyIf: ('source', 'tap'),
              children: [
                Ui.workflow(
                  'addTap',
                  label: 'Add a tap',
                  isChild: true,
                  onStart: 'startTap',
                  onConfirm: 'addTap',
                  steps: [
                    Ui.step(
                      'cans',
                      label: 'Cans',
                      help: 'How many cans',
                      children: [
                        Ui.number(
                          'cans',
                          label: 'Cans',
                          value: '#cans',
                          min: 0,
                          max: 9,
                        ),
                        Ui.dialog('why', label: 'Why'),
                      ],
                    ),
                    Ui.step('name', label: 'Name', help: 'Its name'),
                  ],
                ),
              ],
            ),
            Ui.step('days', label: 'Days', help: 'When to water'),
          ],
        ),
      ],
    ),
    Ui.region(
      'settings',
      label: 'Settings',
      isOverlay: true,
      children: [
        Ui.page('menu', label: 'Menu'),
        Ui.page('language', label: 'Language'),
      ],
    ),
  ],
);

/// The actions of the garden, next to those every shell has
Map<String, ShellAction> gardenActions([
  ShellTexts texts = const ShellTexts(),
]) => {
  ...coreActionsOf(texts),
  'openSettings': ShellAction(
    icon: 'settings',
    label: 'Settings',
    run: (c) =>
        c.shell.navigation.open(c.shell.tree.childByPath('/settings/menu')),
  ),
  'openTips': ShellAction(
    icon: 'info',
    label: 'Tips',
    help: 'Shows tips',
    run: (_) {},
  ),
  'startTap': ShellAction(
    icon: 'plus',
    label: 'Start',
    run: (c) => c.place.set('/plan/#values/cans', 2),
  ),
  'addTap': ShellAction(
    icon: 'plus',
    label: 'Add',
    run: (c) => c.place.set('/plan/#values/added', true, extend: true),
  ),
  'clearBed': ShellAction(
    icon: 'trash',
    label: 'Clear',
    confirmation: 'Clear the bed?',
    run: (c) => c.shell.edit(
      () => c.shell.tree.childByPath('/beds').set('./#values/water', 0),
    ),
  ),
};

/// A shell for the garden, without a router
Shell gardenShell({
  Tree<Json>? tree,
  ShellTexts texts = const ShellTexts(),
  Map<String, ControlCheck> checks = uiControlChecks,
}) {
  final garden = tree ?? gardenTree();
  final navigation = TreeNavigation(garden);
  return Shell(
    tree: garden,
    navigation: navigation,
    actions: gardenActions(texts),
    texts: texts,
    checks: checks,
  )..onStateChange = navigation.refresh;
}
