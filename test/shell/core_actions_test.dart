// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

import '../garden.dart';

void main() {
  late Shell shell;
  setUp(() => shell = gardenShell());

  String main() => shell.navigation.positions['main']!;
  Tree<Json> at(String path) => shell.tree.childByPath(path);
  ActionContext on(String path) => ActionContext(shell: shell, place: at(path));

  group('coreActionsOf(texts)', () {
    test('nav.up and nav.close leave a place', () {
      shell
        ..navigate('/settings/language')
        ..run('nav.up');
      expect(shell.navigation.positions['settings'], '/settings/menu');
      shell.run('nav.close');
      expect(shell.navigation.positions, isNot(contains('settings')));
    });

    test('workflow.next, back and leave walk through a workflow', () {
      shell
        ..navigate('/plan/setup')
        ..run('workflow.next');
      expect(main(), '/plan/setup/taps');
      shell
        ..run('workflow.back')
        ..run('workflow.leave');
      expect(main(), '/plan');
    });

    test('workflow.steps opens the page with all steps, and closes it', () {
      expect(
        shell.textOf(shell.blockedBy(StepsPage.action, at('/plan/setup'))),
        'There is no such place.',
      );
      StepsPage.addTo(shell.tree, label: 'All steps');
      shell
        ..navigate('/plan/setup')
        ..run(StepsPage.action);
      final page = StepsPage.of(at('/plan/setup'))!;
      expect(shell.navigation.positions['setupSteps'], page.path);
      final action = shell.actions[StepsPage.action]!;
      expect(action.isActive!(on('/plan/setup')), isTrue);
      shell.run(StepsPage.action);
      expect(action.isActive!(on('/plan/setup')), isFalse);
      expect(main(), '/plan/setup/source');
    });

    test('do nothing where there is nowhere to go', () {
      shell.navigate('/plan/setup/source');
      shell.actions['workflow.back']!.run(on('/plan/setup'));
      expect(main(), '/plan/setup/source');
      shell.navigate('/plan/setup/days');
      shell.actions['workflow.next']!.run(on('/plan/setup'));
      expect(main(), '/plan/setup/days');

      shell.navigate('/');
      shell.actions['nav.up']!.run(on('/'));
      shell.actions['workflow.leave']!.run(on('/'));
      expect(main(), '/');
      expect(shell.blockedBy('workflow.next', shell.tree), isNull);
    });

    test('flow.cancel and flow.confirm finish a child workflow', () {
      shell.navigate('/plan/setup/taps/addTap');
      expect(at('/plan').get<int>('#values/cans'), 2);
      shell.run('flow.cancel');
      expect(at('/plan').get<int>('#values/cans'), 1);

      shell
        ..navigate('/plan/setup/taps/addTap/name')
        ..run('flow.confirm');
      expect(main(), '/plan/setup/taps');
      expect(at('/plan').get<bool>('#values/added'), isTrue);
    });

    test('are blocked by what the app says about the steps', () {
      shell.reportOf = (step) => step.key == 'source'
          ? const StepReport(status: 'problem', blockedBy: 'Choose first')
          : null;
      shell.navigate('/plan/setup/source');
      expect(shell.run('workflow.next').reason, 'Choose first');
      shell.navigate('/plan/setup/days');
      expect(shell.run('flow.confirm').reason, 'Choose first');
    });

    test('undo and redo say when there is nothing', () {
      shell.navigate('/beds');
      expect(
        shell.textOf(shell.run('undo').reason),
        'There is nothing to undo here.',
      );
      expect(
        shell.textOf(shell.run('redo').reason),
        startsWith('There is nothing'),
      );
      shell
        ..setValue(at('/beds/water'), 50)
        ..run('undo');
      expect(at('/beds').get<int>('#values/water'), 30);
      shell.run('redo');
      expect(at('/beds').get<int>('#values/water'), 50);
    });

    test('prompt.yes and prompt.no answer a question', () {
      shell
        ..navigate('/beds/area/soil')
        ..run('clearBed')
        ..run('prompt.no');
      expect(shell.prompt, isNull);
      expect(at('/beds').get<int>('#values/water'), 30);
      shell
        ..run('clearBed')
        ..run('prompt.yes');
      expect(at('/beds').get<int>('#values/water'), 0);
    });

    test('search opens and closes the search field', () {
      shell.run('search');
      expect(shell.isSearching, isTrue);
      expect(shell.actions['search']!.isActive!(on('/')), isTrue);
      shell.run('search');
      expect(shell.isSearching, isFalse);
    });
  });
}
