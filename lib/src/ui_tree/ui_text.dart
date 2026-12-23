// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';

/// The language every text must have
const fallbackLanguage = 'en';

// .............................................................................
/// Creates a text in several languages. English is mandatory.
/// - [more] The text in any other language, by its code, e.g. `zh-Hant`
Json text(
  String en, {
  String? de,
  String? fr,
  Map<String, String> more = const {},
}) => {'en': en, 'de': ?de, 'fr': ?fr, ...more};

// .............................................................................
/// Returns true if [value] is a text in several languages: a map whose keys
/// all are codes of languages, such as `de`, `zh-Hant` or `fil`.
///
/// Codes with three letters look like any short key. So they count only next
/// to one with two letters.
bool isText(Object? value) =>
    value is Map &&
    value.isNotEmpty &&
    value.entries.every(
      (e) => _languageCode.hasMatch('${e.key}') && e.value is String,
    ) &&
    value.keys.any((e) => _shortCode.hasMatch('$e'));

final _languageCode = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$');
final _shortCode = RegExp(r'^[a-z]{2}(-|$)');

// .............................................................................
/// Returns [value] in the first of the [languages] it has.
///
/// - A map holds a translation per language. English is the last resort.
/// - A plain string is a name given by a user. It is the same in all
///   languages.
String pickText(Object? value, List<String> languages) {
  if (value is! Map) {
    return value?.toString() ?? '';
  }

  for (final language in [...languages, fallbackLanguage]) {
    final result = value[language];
    if (result is String) {
      return result;
    }
  }
  return '';
}

// .............................................................................
/// Replaces the placeholders `{name}` in [template] by what [valueOf]
/// returns. Placeholders it returns null for remain.
String fillText(String template, String? Function(String name) valueOf) =>
    template.replaceAllMapped(
      _placeholder,
      (match) => valueOf(match.group(1)!) ?? match.group(0)!,
    );

final _placeholder = RegExp(r'\{([\w/]+)\}');
