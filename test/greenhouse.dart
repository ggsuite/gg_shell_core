// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';

/// A greenhouse with all that comes from below:
///
/// - `tools`: a sheet over the right part of a place
/// - `hoses`: a sheet over everything, with a dialog and a child workflow that
///   are opened from several places
/// - `setup`: a workflow with a page of all its steps
Tree<Json> greenhouseTree() {
  final tree = Ui.app(
    'greenhouse',
    label: 'Greenhouse',
    view: 'start',
    rents: rent(navLeft: 'openDoor'),
    children: [_beds(), _plan(), _hoses()],
  );
  StepsPage.addTo(
    tree,
    label: const ShellTexts()[ShellText.allSteps],
    help: const ShellTexts()[ShellText.allStepsHelp],
  );
  return tree;
}

Tree<Json> _beds() => Ui.page(
  'beds',
  label: 'Beds',
  undo: true,
  values: {'water': 1, 'hose': 'none'},
  children: [
    Ui.region(
      'plants',
      label: 'Plants',
      priority: 1,
      children: [
        Ui.item('rose', label: 'Rose'),
        Ui.item('tulip', label: 'Tulip'),
      ],
    ),
    Ui.region(
      'area',
      label: 'Area',
      children: [
        Ui.page('overview', label: 'Overview'),
        Ui.page(
          'soil',
          label: 'Soil',
          children: [Ui.page('depth', label: 'Depth')],
        ),
        Ui.sheet(
          'tools',
          label: 'Tools',
          children: [
            Ui.page(
              'box',
              label: 'Box',
              children: [
                Ui.number(
                  'water',
                  label: 'Water',
                  value: '#water',
                  min: 0,
                  max: 9,
                ),
              ],
            ),
            Ui.page('rake', label: 'Rake'),
          ],
        ),
      ],
    ),
  ],
);

Tree<Json> _plan() => Ui.page(
  'plan',
  label: 'Plan',
  undo: true,
  values: {'hose': 'none', 'days': 1},
  children: [
    Ui.workflow(
      'setup',
      label: 'Setup',
      isChild: true,
      steps: [
        Ui.step('source', label: 'Source', help: 'S'),
        Ui.step('hose', label: 'Hose', help: 'H'),
        Ui.step(
          'days',
          label: 'Days',
          help: 'D',
          children: [
            Ui.number('days', label: 'Days', value: '#days', min: 0, max: 9),
          ],
        ),
        Ui.step('done', label: 'Done', help: 'E'),
      ],
    ),
  ],
);

Tree<Json> _hoses() => Ui.sheet(
  'hoses',
  label: 'Hoses',
  children: [
    Ui.page(
      'list',
      label: 'List',
      children: [
        Ui.dialog(
          'hose',
          label: 'Hose',
          values: {'name': ''},
          onStart: 'prepareHose',
          onConfirm: 'addHose',
          children: [
            Ui.textField('name', label: 'Name', value: '#name', initial: ''),
          ],
        ),
      ],
    ),
    Ui.workflow(
      'wizard',
      label: 'Wizard',
      isChild: true,
      steps: [
        Ui.step('length', label: 'Length', help: 'L'),
        Ui.step('color', label: 'Color', help: 'C'),
      ],
    ),
  ],
);

/// A shell for the greenhouse, without a router
/// - [reports] What the app says about the steps, by their keys
Shell greenhouseShell({Map<String, StepReport> reports = const {}}) {
  final tree = greenhouseTree();
  final navigation = TreeNavigation(tree);
  void setName(ActionContext c, String name) =>
      c.place.set('./#values/name', name);

  return Shell(
      tree: tree,
      navigation: navigation,
      actions: {
        ...coreActionsOf(const ShellTexts()),
        'openDoor': ShellAction(icon: 'x', label: 'Door', run: (_) {}),
        'prepareHose': ShellAction(
          icon: 'x',
          label: 'Prepare',
          run: (c) => setName(c, '${UiFlow(c.place).start ?? 'new'}'),
        ),
        'addHose': ShellAction(
          icon: 'x',
          label: 'Add',
          run: (c) =>
              UiFlow(c.place).result = c.place.get<String>('#values/name'),
        ),
      },
    )
    ..onStateChange = navigation.refresh
    ..reportOf = (step) => reports[step.key];
}
