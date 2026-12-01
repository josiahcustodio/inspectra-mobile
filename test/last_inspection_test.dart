import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:clowtec_inspector/data/models/checklist_template.dart';
import 'package:clowtec_inspector/data/models/last_inspection.dart';
import 'package:clowtec_inspector/providers/rating_provider.dart';
import 'package:clowtec_inspector/ui/widgets/checklist_item_card.dart';

/// Pins what the form remembers from an establishment's previous inspection:
/// which checklist, which items failed, and which of two logs counts as last.
void main() {
  final log = {
    'id': 'log-1',
    'establishment_id': 'est-1',
    'category_id': 3,
    'inspection_date': '2026-11-20T01:00:00.000Z',
    'results': [
      {'checklist_item_id': 'a', 'answer': 'Pass'},
      {'checklist_item_id': 'b', 'answer': 'Fail'},
      {'checklist_item_id': 'c', 'answer': 'NA'},
      {'checklist_item_id': 7, 'answer': 'Fail'},
      {'answer': 'Fail'}, // no item id: nothing to mark
    ],
  };

  test('a log yields its category and only the failed item ids', () {
    final last = LastInspection.fromLog(log);
    expect(last.logId, 'log-1');
    expect(last.categoryId, '3');
    expect(last.failedItemIds, {'b', '7'});
  });

  test('a log row without results has no failed items', () {
    expect(LastInspection.fromLog({'id': 'x'}).failedItemIds, isEmpty);
  });

  test('it survives the box round-trip', () {
    final revived = LastInspection.fromJson(
        jsonDecode(jsonEncode(LastInspection.fromLog(log).toJson()))
            as Map<String, dynamic>);
    expect(revived.logId, 'log-1');
    expect(revived.categoryId, '3');
    expect(revived.inspectionDate, '2026-11-20T01:00:00.000Z');
    expect(revived.failedItemIds, {'b', '7'});
  });

  test('the later inspection wins, across timestamp spellings', () {
    const older = LastInspection(logId: 'o', inspectionDate: '2026-11-20T01:00:00+00:00');
    const newer = LastInspection(logId: 'n', inspectionDate: '2026-11-20T02:00:00.000Z');
    const undated = LastInspection(logId: 'u');
    expect(newer.isNewerThan(older), isTrue);
    expect(older.isNewerThan(newer), isFalse);
    expect(older.isNewerThan(older), isFalse);
    expect(older.isNewerThan(null), isTrue);
    expect(older.isNewerThan(undated), isTrue);
    expect(undated.isNewerThan(older), isFalse);
    expect(undated.isNewerThan(null), isTrue);
  });

  testWidgets('only an item that failed last time carries the badge', (tester) async {
    Future<void> pump(bool failedLastTime) => tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => RatingProvider(),
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ChecklistItemCard(
                    item: ChecklistTemplate.empty('b'),
                    failedLastTime: failedLastTime,
                  ),
                ),
              ),
            ),
          ),
        );

    await pump(true);
    expect(find.text('Failed last inspection'), findsOneWidget);
    await pump(false);
    expect(find.text('Failed last inspection'), findsNothing);
  });
}
