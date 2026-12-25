// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:convert';

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

import '../garden.dart';

void main() {
  late Shell shell;
  setUp(() => shell = gardenShell());

  Tree<Json> at(String path) => shell.tree.childByPath(path);
  String? reason(ShellResult result) =>
      result.isOk ? null : shell.textOf(result.reason);
  int water() => at('/beds').get<int>('#values/water');

  group('navigate(target)', () {
    test('takes a path or a deep link', () {
      expect(shell.navigate('/beds/area/soil').isOk, isTrue);
      expect(shell.navigate('/beds?bed=roses').isOk, isTrue);
      expect(shell.navigation.positions['bed'], '/beds/bed/roses');
      expect(reason(shell.navigate('/nope')), 'There is no such place.');
    });
  });

  group('run(id, place)', () {
    test('refuses what there is not, or what is not offered', () {
      expect(reason(shell.run('fly')), contains('fly'));
      expect(reason(shell.run('clearBed')), 'This is not offered here.');
      expect(
        reason(shell.run('openTips', place: at('/beds'))),
        'This is not offered here.',
      );
      expect(shell.run('openTips').isOk, isTrue);
    });

    test('says why an action is not possible', () {
      shell.navigate('/beds');
      expect(reason(shell.run('undo')), 'There is nothing to undo here.');
      expect(shell.blockedBy('undo', at('/beds')), isNotNull);
      expect(shell.blockedBy('openTips', shell.tree), isNull);
      expect(shell.blockedBy('unknown', shell.tree), isNull);
    });

    test('asks before something is destroyed', () {
      shell.navigate('/beds/area/soil');
      expect(reason(shell.run('clearBed')), startsWith('Waits for'));
      expect(shell.prompt?['question'], 'Clear the bed?');
      expect(reason(shell.run('undo')), startsWith('Waits for'));

      shell.run('prompt.no');
      expect(water(), 30);
      expect(shell.run('prompt.yes').isOk, isFalse);

      shell
        ..run('clearBed')
        ..run('prompt.yes');
      expect(water(), 0);
    });

    test('forgets a question when the user goes somewhere else', () {
      shell
        ..navigate('/beds/area/soil')
        ..run('clearBed')
        ..navigate('/');
      expect(shell.prompt, isNull);
    });
  });

  group('setValue(element, value)', () {
    test('sets, inherits and refuses', () {
      shell.navigate('/beds?bed=herbs/basil&area=soil');
      final kind = at('/beds/area/soil/kind');
      expect(UiValue(kind).value, 'sand');
      expect(shell.setValue(kind, 'clay').isOk, isTrue);
      expect(UiValue(kind).value, 'clay');
      expect(shell.setValue(kind, null).isOk, isTrue);
      expect(UiValue(kind).value, 'sand');
      expect(
        reason(shell.setValue(kind, 'stone')),
        'This value is not allowed here.',
      );
    });

    test('needs somebody the value belongs to', () {
      final result = shell.setValue(at('/beds/area/soil/kind'), 'clay');
      expect(reason(result), contains('Nothing is chosen'));
    });

    test('takes the kinds of controls the shell is told', () {
      final tree = Ui.page(
        'page',
        label: 'Page',
        values: {},
        children: [
          Ui.control('color', kind: 'color', label: 'Color', value: '#color'),
        ],
      );
      final shell = gardenShell(
        tree: tree,
        checks: {'color': (_, value) => value == 'red'},
      );
      final color = tree.childByPath('/color');
      expect(shell.setValue(color, 'blue').isOk, isFalse);
      expect(shell.setValue(color, 'red').isOk, isTrue);
      expect(UiValue(color).value, 'red');
    });

    test('refuses a value of another kind than the own one', () {
      // A choice that mixes numbers and a text, below an inherited number
      final page = Ui.page(
        'page',
        label: 'Page',
        undo: true,
        values: {},
        children: [
          Ui.choice(
            'rain',
            label: 'Rain',
            value: '#rain',
            options: const [UiOption(1), UiOption(2), UiOption('off')],
          ),
        ],
      );
      final tree = Ui.app(
        'app',
        label: 'App',
        view: 'start',
        children: [
          Ui.page('all', label: 'All', values: {'rain': 1}, children: [page]),
        ],
      );
      final shell = gardenShell(tree: tree)..navigate('/all/page');
      final rain = page.childByPath('/rain');
      const text = 'The stored value is of another kind. Reset it first.';

      void expectRefused(Object value) {
        final before = jsonEncode(tree.toJson());
        final couldUndo = shell.canUndo;
        expect(UiValue(rain).check(value), UiRefusal.otherKind);
        expect(reason(shell.setValue(rain, value)), text);
        expect(jsonEncode(tree.toJson()), before);
        expect(shell.canUndo, couldUndo);
      }

      // An inherited value is not replaced
      expect(UiValue(rain).value, 1);
      expect(shell.setValue(rain, 'off').isOk, isTrue);
      expectRefused(2);

      // After a reset any kind is taken
      expect(shell.setValue(rain, null).isOk, isTrue);
      expect(shell.setValue(rain, 2).isOk, isTrue);
      expectRefused('off');

      // The control is asked first
      expect(UiValue(rain).check('on'), UiRefusal.notAllowed);

      // Nothing refused is in the history
      shell.undo();
      expect(UiValue(rain).isOwn, isFalse);
    });
  });

  group('edit(change)', () {
    test('goes into the history of the place, gestures as a whole', () {
      shell.navigate('/beds');
      for (final value in [40, 50]) {
        shell.setValue(at('/beds/water'), value, gesture: 'drag');
      }
      expect(shell.canUndo, isTrue);
      shell.undo();
      expect(water(), 30);
      expect(shell.canRedo, isTrue);
      shell.redo();
      expect(water(), 50);
      shell.undo();

      // Another place has a history of its own
      shell.navigate('/plan');
      expect(shell.canRedo, isFalse);
    });

    test('keeps nothing where nobody has a history', () {
      shell
        ..edit(() => shell.tree.set('./#values/x', 1, extend: true))
        ..edit(() {});
      expect(shell.canUndo, isFalse);
    });

    test('joins what is changed within another change', () {
      shell
        ..navigate('/beds')
        ..edit(() {
          shell
            ..setValue(at('/beds/water'), 40)
            ..setValue(at('/beds/name'), 'East');
        })
        ..undo();
      expect(water(), 30);
      expect(at('/beds').get<String>('#values/name'), 'South');
    });
  });

  group('clearHistory(node)', () {
    const flow = '/plan/setup/taps/addTap';
    int cans() => at('/plan').get<int>('#values/cans');

    // Opens another document: replaces the app data of a node as a whole
    void load(String path, Json values) =>
        at(path).set<Json>('./#values', values, extend: true);
    void loadBed() => load('/beds', {'water': 70, 'name': 'North'});

    test('keeps undo from changing data that were replaced', () {
      shell
        ..navigate('/beds')
        ..setValue(at('/beds/water'), 40);
      loadBed();
      shell
        ..clearHistory(at('/beds'))
        ..undo();
      expect(water(), 70);
      expect(shell.canUndo, isFalse);
    });

    test('keeps redo from changing data that were replaced', () {
      shell
        ..navigate('/beds')
        ..setValue(at('/beds/water'), 40)
        ..undo();
      loadBed();
      shell
        ..clearHistory(at('/beds'))
        ..redo();
      expect(water(), 70);
      expect(shell.canRedo, isFalse);
    });

    test('has open child workflows take back only what comes after', () {
      shell
        ..navigate('$flow/cans/why')
        ..setValue(at('$flow/cans/cans'), 7);
      load('/plan', {'source': 'tap', 'cans': 9});
      shell
        ..clearHistory(at('/plan'))
        ..setValue(at('$flow/cans/cans'), 5)
        ..cancelFlow(at(flow));
      expect(cans(), 9);
      expect(shell.canUndo, isFalse);
    });

    for (final path in ['/', '/beds', '/beds/bed/herbs']) {
      test('called with $path empties the history of /beds', () {
        shell
          ..navigate('/beds')
          ..setValue(at('/beds/water'), 40)
          ..clearHistory(path == '/' ? shell.tree : at(path));
        expect(shell.canUndo, isFalse);
        expect(water(), 40);
      });
    }

    test('leaves the histories of other places alone', () {
      shell
        ..navigate('/beds')
        ..setValue(at('/beds/water'), 40)
        ..clearHistory(at('/plan'))
        ..undo();
      expect(water(), 30);
    });

    test('drops the change it is called in, but not the next one', () {
      shell
        ..navigate('/beds')
        ..setValue(at('/beds/water'), 40)
        ..edit(() {
          loadBed();
          shell.clearHistory(at('/beds'));
        });
      expect(shell.canUndo, isFalse);

      shell
        ..setValue(at('/beds/water'), 45)
        ..undo();
      expect(water(), 70);
    });

    test('tells that the state has changed', () {
      var changes = 0;
      shell
        ..onStateChange = (() => changes++)
        ..clearHistory(shell.tree);
      expect(changes, 1);
    });
  });

  group('child workflows', () {
    const flow = '/plan/setup/taps/addTap';
    int cans() => at('/plan').get<int>('#values/cans');

    test('that are left otherwise keep the changes as one step', () {
      shell
        ..navigate(flow)
        ..setValue(at('$flow/cans/cans'), 7)
        ..navigate('/plan/setup/days');
      expect(cans(), 7);
      shell.undo();
      expect(cans(), 1);
      expect(shell.canUndo, isFalse);
    });

    test('are cancelled together with what lies over them', () {
      shell
        ..navigate('$flow/cans/why')
        ..setValue(at('$flow/cans/cans'), 5)
        ..cancelFlow(at(flow));
      expect(cans(), 1);
      expect(shell.navigation.positions['main'], '/plan/setup/taps');
    });

    test('run what they have to do when they are confirmed', () {
      shell
        ..navigate('$flow/name')
        ..confirmFlow(at(flow));
      expect(at('/plan').get<bool>('#values/added'), isTrue);
      expect(shell.navigation.positions['main'], '/plan/setup/taps');
    });

    test('a workflow that lies over nothing leads to the page above', () {
      shell
        ..navigate('/plan/setup/days')
        ..run('flow.confirm');
      expect(shell.navigation.positions['main'], '/plan');
    });
  });

  test('escape() leaves what lies on top, one after the other', () {
    shell
      ..navigate('/beds/area/soil')
      ..navigate('/settings/menu')
      ..run('search')
      ..escape();
    expect(shell.isSearching, isFalse);
    shell.escape();
    expect(shell.navigation.positions, isNot(contains('settings')));

    shell
      ..run('clearBed')
      ..escape();
    expect(shell.prompt, isNull);

    shell
      ..navigate('/plan/setup/taps/addTap')
      ..escape();
    expect(shell.navigation.positions['main'], '/plan/setup/taps');
    shell.escape();
    expect(shell.navigation.positions['main'], '/plan/setup/taps');
  });

  test('isSearching ends where another place rents the search', () {
    final queries = <String>[];
    shell
      ..onQuery = queries.add
      ..run('search')
      ..navigate('/beds');
    expect(shell.isSearching, isFalse);
    expect(queries, ['']);
  });

  group('a place that rents the search with searchIsOpen', () {
    late List<String> queries;
    setUp(() {
      queries = [];
      shell.onQuery = queries.add;
      at('/beds').data[UiSlot.search] = rent(
        search: 'beds',
        searchIsOpen: true,
      )[UiSlot.search];
    });

    test('opens with the field open, but does not take the focus', () {
      shell.navigate('/');
      expect(shell.isSearching, isFalse);
      shell.navigate('/beds');
      expect(shell.isSearching, isTrue);
      expect(shell.searchTakesFocus, isFalse);
      // A text of a link is still there
      expect(queries, isEmpty);
    });

    test('keeps the field as the user wants it until it is left', () {
      shell
        ..navigate('/beds')
        ..run('search');
      expect(shell.isSearching, isFalse);

      // Another page below it, the same search
      shell.navigate('/beds/area/soil');
      expect(shell.isSearching, isFalse);

      // What the user opens takes the focus
      shell.run('search');
      expect(shell.isSearching, isTrue);
      expect(shell.searchTakesFocus, isTrue);

      // Opened again the place decides again
      shell
        ..run('search')
        ..navigate('/')
        ..navigate('/beds');
      expect(shell.isSearching, isTrue);
      expect(shell.searchTakesFocus, isFalse);
    });

    test('gets a field without the text of the place before', () {
      shell
        ..navigate('/')
        ..run('search')
        ..navigate('/beds');
      expect(shell.isSearching, isTrue);
      expect(shell.searchTakesFocus, isFalse);
      expect(queries, ['']);

      // The place after it did not ask for an open field
      shell.navigate('/');
      expect(shell.isSearching, isFalse);
      expect(queries, ['', '']);
    });

    test('is left by the second escape, the first one closes the field', () {
      shell
        ..navigate('/beds/area/soil')
        ..escape();
      expect(shell.isSearching, isFalse);
      expect(shell.navigation.positions['main'], startsWith('/beds'));
    });
  });

  test('openSearch() shows the field without the focus', () {
    shell.openSearch();
    expect(shell.isSearching, isTrue);
    expect(shell.searchTakesFocus, isFalse);

    // It belongs to the place renting the search now
    shell.navigate('/beds');
    expect(shell.isSearching, isFalse);
  });

  test('a search the user has opened stays while its place stays', () {
    shell
      ..run('search')
      ..navigate('/plan');
    expect(shell.isSearching, isTrue);
    expect(shell.searchTakesFocus, isTrue);
  });

  test('hover(element) shows a help for a while, focus(element) stays', () {
    final water = at('/beds/water');
    final mulch = at('/beds/mulch');
    shell
      ..navigate('/beds')
      ..focus(water)
      ..hover(mulch);
    expect(shell.focused, same(mulch));
    shell.hover(null);
    expect(shell.focused, same(water));
    shell.navigate('/');
    expect(shell.focused, isNull);
  });

  test('languages tells who listens', () {
    List<String>? told;
    shell
      ..onLanguagesChange = ((value) => told = value)
      ..languages = ['de'];
    expect(told, ['de']);
    expect(shell.textOf(UiNode(shell.tree).label), 'Garten');
  });

  test('works without anybody listening', () {
    final tree = gardenTree();
    final shell = Shell(
      tree: tree,
      navigation: TreeNavigation(tree),
      actions: gardenActions(),
    );
    shell
      ..languages = ['de']
      ..navigate('/beds')
      ..setValue(tree.childByPath('/beds/water'), 50)
      ..undo();
    expect(UiValue(tree.childByPath('/beds/water')).value, 30);
  });

  test('onPositionChange() follows a position somebody else has changed', () {
    shell.navigation.open(at('/plan/setup/source'));
    shell.onPositionChange();
    expect(UiFlow(at('/plan/setup')).visited, ['source']);
  });

  test('StepReport holds a status and what blocks the step', () {
    // Not const, since it usually is made of what an app computes
    final reason = ['Choose', 'first'].join(' ');
    final report = StepReport(status: 'problem', blockedBy: reason);
    expect(report.status, 'problem');
    expect(report.blockedBy, 'Choose first');
  });

  group('ShellAccess.refusalOf(action)', () {
    test('allows all, some or nothing', () {
      const refused = ShellText.notAllowedFromOutside;
      expect(const ShellAccess().refusalOf(action: 'undo'), isNull);
      expect(const ShellAccess(isReadOnly: true).refusalOf(), refused);

      const some = ShellAccess(allowedActions: {'undo'});
      expect(some.refusalOf(), isNull);
      expect(some.refusalOf(action: 'undo'), isNull);
      expect(some.refusalOf(action: 'redo'), refused);
    });
  });
}
