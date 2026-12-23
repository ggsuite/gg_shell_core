// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

void main() {
  /// A page with a dialog, over which there may be an overlay
  Tree<Json> build({bool dialogShows = false, bool overlayShows = false}) =>
      Ui.page(
        'root',
        label: 'Root',
        children: [
          Ui.page(
            'page',
            label: 'Page',
            children: [
              Ui.dialog('dialog', label: 'Dialog', showsBehind: dialogShows),
            ],
          ),
          Ui.region(
            'overlay',
            label: 'Overlay',
            isOverlay: true,
            children: [Ui.page('top', label: 'Top', showsBehind: overlayShows)],
          ),
        ],
      );

  List<String> visible(Tree<Json> tree, List<String> open) {
    final navigation = TreeNavigation(tree);
    for (final path in open) {
      navigation.open(tree.childByPath(path));
    }
    return [for (final e in navigation.places.visible) e.path];
  }

  const dialog = '/page/dialog';
  const top = '/overlay/top';

  group('visible', () {
    test('ends at a dialog and an overlay', () {
      expect(visible(build(), ['/page']), ['/page']);
      expect(visible(build(), [dialog]), [dialog]);
      expect(visible(build(), [dialog, top]), [top]);
    });

    test('goes on below a place that shows what is behind it', () {
      expect(visible(build(dialogShows: true), [dialog]), [dialog, '/page']);
      expect(visible(build(overlayShows: true), ['/page', top]), [
        top,
        '/page',
      ]);
      expect(visible(build(overlayShows: true), [dialog, top]), [top, dialog]);
    });
  });

  test('firstOf(kind) and modal find places', () {
    final tree = build();
    final navigation = TreeNavigation(tree)..open(tree.childByPath(dialog));
    final places = navigation.places;
    expect('${places.firstOf(UiKind.dialog)}', dialog);
    expect(places.firstOf(UiKind.workflow), isNull);
    expect(places.modal.map((e) => '$e'), [dialog]);
  });
}
