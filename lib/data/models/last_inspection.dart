import '../../core/sanitary_order.dart';

// [REF: LAST_INSPECTION]
/// What the form remembers about an establishment's previous inspection: the
/// checklist it was scored against and the items that failed.
///
/// Derived from the inspection log, never entered — the log already records
/// both, so this is only the slice of it the next inspection needs offline.
/// Stored as JSON in the `last_inspections` box, keyed by establishment id
/// (see OfflineService.rememberInspection and [REF: LAST_INSPECTION_SYNC]).
class LastInspection {
  final String logId;
  final String? inspectionDate;
  final String? categoryId;
  final Set<String> failedItemIds;

  const LastInspection({
    required this.logId,
    this.inspectionDate,
    this.categoryId,
    this.failedItemIds = const {},
  });

  /// The checklist item ids marked Fail in a log's `results` array.
  static Set<String> failedIn(List? results) => {
        for (final r in results ?? const [])
          if (r is Map &&
              r['answer'] == SanitaryOrder.failAnswer &&
              r['checklist_item_id'] != null)
            r['checklist_item_id'].toString(),
      };

  /// From an `inspection_logs` row or a queued log's JSON — the same keys.
  factory LastInspection.fromLog(Map<String, dynamic> log) => LastInspection(
        logId: log['id']?.toString() ?? '',
        inspectionDate: log['inspection_date'] as String?,
        categoryId: log['category_id']?.toString(),
        failedItemIds: failedIn(log['results'] as List?),
      );

  factory LastInspection.fromJson(Map<String, dynamic> json) => LastInspection(
        logId: json['log_id'] as String? ?? '',
        inspectionDate: json['date'] as String?,
        categoryId: json['category_id'] as String?,
        failedItemIds: {...?(json['failed'] as List?)?.map((e) => e.toString())},
      );

  Map<String, dynamic> toJson() => {
        'log_id': logId,
        'date': inspectionDate,
        'category_id': categoryId,
        'failed': failedItemIds.toList(),
      };

  LastInspection withFailed(Set<String> failed) => LastInspection(
        logId: logId,
        inspectionDate: inspectionDate,
        categoryId: categoryId,
        failedItemIds: failed,
      );

  /// Same rule the web uses to pick "the latest" log: a dated inspection beats
  /// an undated one, and an undated one only counts when there is nothing else.
  bool isNewerThan(LastInspection? other) {
    if (other == null) return true;
    final mine = DateTime.tryParse(inspectionDate ?? '');
    if (mine == null) return false;
    final theirs = DateTime.tryParse(other.inspectionDate ?? '');
    return theirs == null || mine.isAfter(theirs);
  }
}
