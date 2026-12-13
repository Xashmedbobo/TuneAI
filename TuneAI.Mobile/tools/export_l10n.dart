import 'dart:convert';
import 'dart:io';
import '../lib/l10n/strings_en.dart';
import '../lib/l10n/strings_uz.dart';
import '../lib/l10n/strings_ru.dart';

void main() {
  final out = Directory('tools/l10n_json');
  out.createSync(recursive: true);
  File('${out.path}/en.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(stringsEn));
  File('${out.path}/uz.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(stringsUz));
  File('${out.path}/ru.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(stringsRu));
  stdout.writeln('exported EN=${stringsEn.length} UZ=${stringsUz.length} RU=${stringsRu.length}');
}
