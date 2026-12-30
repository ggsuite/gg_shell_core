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
import '../greenhouse.dart';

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

    group('runs what a menu offers', () {
      setUp(() {
        shell.actions.addAll({
          'sort': ShellAction(
            icon: 'sort',
            label: 'Sort',
            children: ['byName'],
            blockedBy: (c) => water() == 0 ? 'Too dry' : null,
          ),
          'byName': ShellAction(
            icon: 'text',
            label: 'By name',
            isDestructive: true,
            run: (c) => c.shell.edit(
              () => at('/beds').set('./#values/sorted', true, extend: true),
            ),
          ),
        });
        at('/beds').data.addAll(
          rent(
            menu: [
              ['undo'],
              ['sort'],
            ],
            menuGlobal: [
              ['openTips'],
            ],
          ),
        );
      });

      test('in any of its groups, but nowhere else', () {
        expect(reason(shell.run('sort')), 'This is not offered here.');
        shell.navigate('/beds');
        expect(shell.run('sort').isOk, isTrue);
        expect(shell.run('openTips', place: at('/beds')).isOk, isTrue);
      });

      test('in a second menu, unless that one is blocked', () {
        expect(reason(shell.run('byName')), 'This is not offered here.');
        shell.navigate('/beds');

        // It is destructive, but has no question
        expect(shell.run('byName').isOk, isTrue);
        expect(shell.prompt, isNull);
        expect(at('/beds').get<bool>('#values/sorted'), isTrue);

        at('/beds').set('./#values/water', 0);
        expect(reason(shell.run('byName')), 'This is not offered here.');
      });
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

  group('a dialog that is there in place and shows what is behind', () {
    late Tree<Json> beds;
    late Tree<Json> water;
    late Tree<Json> mode;
    late Shell shell;

    setUp(() {
      beds = Ui.page(
        'beds',
        label: 'Beds',
        undo: true,
        values: {'water': 1},
        rents: rent(toolbar: ['undo']),
        children: [
          Ui.number('water', label: 'W', value: '#water', min: 0, max: 9),
          Ui.dialog('tidy', label: 'Tidy', inPlace: true, showsBehind: true),
        ],
      );
      shell = gardenShell(
        tree: Ui.app('app', label: 'App', children: [beds]),
      )..navigate('/beds');
      water = beds.childByPath('./water');
      mode = beds.childByPath('./tidy');
      shell.openFlow(mode);
    });

    test('is a mode of the place below, which is still used', () {
      final reader = ShellReader(shell);
      expect(reader.slots['title'], 'Beds');
      expect((reader.slots['navLeft'] as Json)['action'], 'flow.cancel');
      expect((reader.slots['navRight'] as Json)['action'], 'flow.confirm');
      expect((reader.slots['toolbar'] as List).length, 1);
      expect(shell.navigation.places.visible, contains(beds));
    });

    test('takes back or keeps as one step what is changed below', () {
      shell
        ..setValue(water, 2)
        ..setValue(water, 3)
        ..run('flow.cancel');
      expect(UiValue(water).value, 1);
      expect(shell.canUndo, isFalse);

      shell
        ..openFlow(mode)
        ..setValue(water, 2)
        ..setValue(water, 3)
        ..run('flow.confirm');
      expect(UiValue(water).value, 3);
      shell.undo();
      expect(UiValue(water).value, 1);
      expect(shell.canUndo, isFalse);
    });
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

  group('a place that rents the search with searchIsPinned', () {
    late String query;
    void pin(String path) => at(path).data[UiSlot.search] = rent(
      search: path,
      searchIsPinned: true,
    )[UiSlot.search];

    setUp(() {
      query = '';
      shell
        ..onQuery = ((text) => query = text)
        ..currentQuery = () => query;
      pin('/beds');
    });

    test('always shows the field, without the focus', () {
      expect(shell.isSearchPinned, isFalse);
      shell.navigate('/beds');
      expect(shell.isSearchPinned, isTrue);
      expect(shell.isSearching, isTrue);
      expect(shell.searchTakesFocus, isFalse);

      // Closing it only clears the text
      query = 'rose';
      shell.isSearching = false;
      expect(query, '');
      expect(shell.isSearching, isTrue);

      shell.navigate('/');
      expect(shell.isSearching, isFalse);
    });

    test('keeps the text of a link, and loses it when it is left', () {
      query = 'rose';
      shell.navigate('/beds');
      expect(query, 'rose');
      shell.navigate('/beds/area/soil');
      expect(query, 'rose');
      shell.navigate('/');
      expect(query, '');
    });

    test('loses the text as well when a running view has pinned it', () {
      at('/beds').data.remove(UiSlot.search);
      shell.navigate('/beds');
      UiNode(at('/beds'))
          .setLive(UiLive.rents, rent(search: 'beds', searchIsPinned: true));
      expect(shell.isSearching, isTrue);

      // It has got the search on its own, so the shell looks again
      shell.navigate('/beds/area/soil');
      query = 'rose';
      shell.navigate('/');
      expect(query, '');
    });

    test('is left by escape once the text is empty', () {
      pin('/settings/menu');
      shell.navigate('/settings/menu');
      query = 'rose';
      shell.escape();
      expect(query, '');
      expect(shell.navigation.positions, contains('settings'));
      shell.escape();
      expect(shell.navigation.positions, isNot(contains('settings')));
    });
  });

  test('escape() leaves a pinned field nobody has typed in', () {
    at('/settings/menu').data
        .addAll(rent(search: 'menu', searchIsPinned: true));
    shell
      ..navigate('/settings/menu')
      ..escape();
    expect(shell.navigation.positions, isNot(contains('settings')));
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

  group('over any page', () {
    late Shell shell;
    setUp(() => shell = greenhouseShell());

    Tree<Json> at(String path) => shell.tree.childByPath(path);
    String uri() => '${shell.navigation.uri}'.replaceAll('%2F', '/');
    String? actionOf(String slot) =>
        (ShellReader(shell).slots[slot] as Json?)?['action'] as String?;
    String hoseOf(String place) => at(place).get<String>('#values/hose');
    void setHose(String place, Object? hose) =>
        at(place).set('./#values/hose', hose! as String);

    const hose = '/hoses/list/hose';

    group('Shell.openFlow(flow)', () {
      test('opens it over a workflow, which stays as it is', () {
        shell
          ..navigate('/plan/setup/source')
          ..navigate('/plan/setup/hose');
        final dots = ShellReader(shell).workflow;

        shell.openFlow(
          at(hose),
          start: 'red',
          onResult: (result) => setHose('/plan', result),
        );
        expect(uri(), '/plan/setup/hose?hoses=list/hose');
        expect(actionOf('navLeft'), 'flow.cancel');
        expect(actionOf('navRight'), 'flow.confirm');
        expect(UiFlow(at(hose)).start, 'red');
        expect(at(hose).get<String>('#values/name'), 'red');

        shell
          ..setValue(at('$hose/name'), 'blue')
          ..run('flow.confirm');
        expect(uri(), '/plan/setup/hose');
        expect(hoseOf('/plan'), 'blue');
        expect(ShellReader(shell).workflow, dots);
        expect(UiFlow(at(hose)).start, isNull);
        expect(UiFlow(at(hose)).result, isNull);

        // All of it is one step, and it belongs to the workflow below
        shell.undo();
        expect(hoseOf('/plan'), 'none');
        expect(at(hose).get<String>('#values/name'), '');
        shell
          ..redo()
          ..run(StepsPage.action)
          ..run('nav.close')
          ..cancelFlow(at('/plan/setup'));
        expect(hoseOf('/plan'), 'none');
      });

      test('hands nothing back when it is cancelled', () {
        var results = 0;
        shell
          ..navigate('/beds/area/soil/depth')
          ..openFlow(at(hose), onResult: (_) => results++)
          ..setValue(at('$hose/name'), 'blue')
          ..run('flow.cancel');
        expect(uri(), '/beds?plants=rose&area=soil/depth');
        expect(at(hose).get<String>('#values/name'), '');
        expect(shell.canUndo, isFalse);

        shell
          ..openFlow(at(hose), onResult: (_) => results++)
          ..escape();
        expect(uri(), '/beds?plants=rose&area=soil/depth');

        shell
          ..openFlow(at(hose), onResult: (_) => results++)
          ..navigate('/plan');
        expect(uri(), '/plan');

        // Who opened it is forgotten
        shell
          ..navigate(hose)
          ..run('flow.confirm');
        expect(results, 0);
        expect(uri(), '/plan?hoses=list');
      });

      test('gives a change to the place its data belong to', () {
        shell
          ..navigate('/beds')
          ..openFlow(at(hose), onResult: (it) => setHose('/beds', it))
          ..confirmFlow(at(hose), result: 'green');
        // What the flow itself says counts
        expect(hoseOf('/beds'), 'new');
        expect(shell.canUndo, isTrue);
        shell.undo();
        expect(hoseOf('/beds'), 'none');
      });

      test('goes back to the page of the sheet it was opened from', () {
        shell
          ..navigate('/plan')
          ..navigate('/hoses/list')
          ..openFlow(at(hose))
          ..run('flow.confirm');
        expect(uri(), '/plan?hoses=list');
        expect(actionOf('navLeft'), 'nav.close');
      });

      test('opens a workflow a sheet has next to its pages', () {
        Object? result;
        final wizard = at('/hoses/wizard');
        shell
          ..navigate('/plan')
          ..openFlow(wizard, onResult: (it) => result = it);
        expect(uri(), '/plan?hoses=wizard/length');
        expect(actionOf('navLeft'), 'flow.cancel');
        shell
          ..run('workflow.next')
          ..confirmFlow(wizard, result: 'long');
        expect(result, 'long');
        expect(uri(), '/plan');
      });

      test('brings back a sheet it had to close', () {
        shell
          ..navigate('/beds/area/soil')
          ..navigate('/beds/area/tools/rake')
          ..openFlow(at('/plan/setup'));
        expect(uri(), '/plan/setup/source');
        shell.run('flow.cancel');
        expect(uri(), '/beds?plants=rose&area=soil&tools=rake');
      });

      test('comes from a workflow that covers nothing, too', () {
        final tree = Ui.app(
          'app',
          label: 'App',
          view: 'start',
          children: [
            Ui.page('home', label: 'Home'),
            Ui.workflow(
              'tour',
              label: 'Tour',
              steps: [
                for (final key in ['a', 'b'])
                  Ui.step(key, label: key, help: key),
              ],
            ),
          ],
        );
        final shell = Shell(
          tree: tree,
          navigation: TreeNavigation(tree),
          actions: coreActionsOf(const ShellTexts()),
        )..navigate('/home');
        shell
          ..openFlow(tree.childByPath('/tour'), start: 1)
          ..run('workflow.leave');
        expect('${shell.navigation.uri}', '/home');
        expect(UiFlow(tree.childByPath('/tour')).start, isNull);
      });

      test('refuses a flow that is open already', () {
        shell.openFlow(at(hose));
        final result = shell.openFlow(at(hose));
        expect(shell.textOf(result.reason), 'This is not offered here.');
      });

      test('does not open a page that was removed meanwhile', () {
        final soil = at('/beds/area/soil');
        shell
          ..navigate('/beds/area/soil')
          ..openFlow(at(hose));
        soil.parent = null;
        (shell.navigation as TreeNavigation).refresh();
        shell.run('flow.cancel');
        expect(uri(), '/beds?plants=rose&area=overview');
      });
    });

    group('Shell.leaveFlow(flow)', () {
      test('closes a sheet that starts with the flow', () {
        final tree = Ui.app(
          'app',
          label: 'App',
          view: 'start',
          children: [
            Ui.sheet(
              'more',
              label: 'More',
              children: [
                Ui.dialog('ask', label: 'Ask'),
                Ui.page('other', label: 'Other'),
                Ui.dialog('second', label: 'Second'),
              ],
            ),
          ],
        );
        final shell = Shell(
          tree: tree,
          navigation: TreeNavigation(tree),
          actions: coreActionsOf(const ShellTexts()),
        );
        for (final action in ['flow.cancel', 'flow.confirm']) {
          shell
            ..navigate('/more')
            ..run(action);
          expect('${shell.navigation.uri}', '/', reason: action);
        }

        // Another one leads to the start of the sheet
        shell
          ..navigate('/more/second')
          ..run('flow.cancel');
        expect('${shell.navigation.uri}', '/?more=ask');
      });
    });

    group('Shell.back()', () {
      test('goes back one level after the other', () {
        shell
          ..navigate('/beds/area/soil')
          ..navigate('/beds/area/tools/rake')
          ..openFlow(at(hose));

        final seen = <String>[];
        while (shell.back()) {
          seen.add(uri());
        }
        expect(seen, [
          '/beds?plants=rose&area=soil&tools=rake',
          '/beds?plants=rose&area=soil&tools=box',
          '/beds?plants=rose&area=soil',
          '/beds?plants=rose&area=overview',
          '/',
        ]);
        // The button at the start does something else
        expect(actionOf('navLeft'), 'openDoor');
        expect(shell.canGoBack, isFalse);
      });

      test('goes back step by step in a workflow', () {
        shell.navigate('/plan/setup/hose');
        expect(shell.back(), isTrue);
        expect(uri(), '/plan/setup/source');
        expect(shell.back(), isTrue);
        expect(uri(), '/plan');
      });

      test('goes back in a workflow with no page above it', () {
        final tree = Ui.workflow(
          'tour',
          label: 'Tour',
          steps: [
            for (final key in ['a', 'b']) Ui.step(key, label: key, help: key),
          ],
        );
        final shell = Shell(
          tree: tree,
          navigation: TreeNavigation(tree),
          actions: coreActionsOf(const ShellTexts()),
        )..navigate('/b');
        expect(shell.back(), isTrue);
        expect('${shell.navigation.uri}', '/a');
        expect(shell.back(), isFalse);
      });

      test('answers a question and ends a search first', () {
        final tree = Ui.app(
          'app',
          label: 'App',
          view: 'start',
          rents: rent(toolbar: ['burn', 'search'], search: 'all'),
        );
        final shell = Shell(
          tree: tree,
          navigation: TreeNavigation(tree),
          actions: {
            ...coreActionsOf(const ShellTexts()),
            'burn': ShellAction(
              icon: 'x',
              label: 'Burn',
              confirmation: 'Burn it?',
              run: (_) {},
            ),
          },
        )..run('search');
        expect(shell.canGoBack, isTrue);
        expect(shell.back(), isTrue);
        expect(shell.isSearching, isFalse);

        shell.run('burn');
        expect(shell.back(), isTrue);
        expect(shell.prompt, isNull);
        expect(shell.back(), isFalse);
      });

      test('does not lock the user in where there is no button', () {
        at('/beds').data[UiSlot.navLeft] = false;
        at('/beds/area/tools/box').data[UiSlot.navLeft] = false;
        shell
          ..navigate('/beds/area/tools')
          ..back();
        expect(uri(), '/beds?plants=rose&area=overview');
        shell.back();
        expect(uri(), '/');
      });
    });

    group('Shell.openStep(step)', () {
      test('goes to a step nobody has been at, and keeps what was entered', () {
        shell
          ..navigate('/plan/setup/days')
          ..setValue(at('/plan/setup/days/days'), 7)
          ..run(StepsPage.action);
        expect(shell.openStep(at('/plan/setup/source')).isOk, isTrue);
        expect(uri(), '/plan/setup/source');
        expect(at('/plan').get<int>('#values/days'), 7);

        // It still is one step of the workflow, which can be cancelled
        shell.run('flow.cancel');
        expect(at('/plan').get<int>('#values/days'), 1);
      });

      test('refuses what lies behind a missing answer, and says why', () {
        shell = greenhouseShell(
          reports: {
            'hose': const StepReport(status: 'problem', blockedBy: 'No hose'),
            'days': const StepReport(status: 'problem', blockedBy: 'No days'),
          },
        )..navigate('/plan/setup/source');

        List<Object?> locks() => [
          for (final step
              in ((ShellReader(shell).workflow!['steps']) as List).cast<Json>())
            step['lockedBy'],
        ];
        expect(locks(), [null, null, 'No hose', 'No hose']);
        final result = shell.openStep(at('/plan/setup/days'));
        expect(shell.textOf(result.reason), 'No hose');
        expect(uri(), '/plan/setup/source');

        // Where something is missing can be opened
        expect(shell.openStep(at('/plan/setup/hose')).isOk, isTrue);

        // Who got there by a link is not locked in
        shell.navigate('/plan/setup/done');
        expect(locks(), [null, null, 'No hose', null]);
      });
    });
  });
}
