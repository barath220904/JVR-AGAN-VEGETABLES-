import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_clock.dart';
import '../../orders/models/order.dart';
import '../../orders/providers/orders_provider.dart';
import '../../workers/models/worker.dart';
import 'report_service.dart';
import 'xlsx_writer.dart';

/// Hands a finished file to the user. Replaced by a fake in tests.
typedef ShareFile = Future<void> Function(String fileName, Uint8List bytes);

/// Opens the system share sheet, from which the file can be saved or sent.
Future<void> shareXlsx(String fileName, Uint8List bytes) async {
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(bytes, mimeType: XlsxWriter.mimeType, name: fileName)],
    fileNameOverrides: [fileName],
  ));
}

/// A file name and the sheets to put in it.
typedef ReportFile = ({String name, List<Sheet> sheets});

/// The sheets inside the "Day Excel" and "Month Excel" downloads.
abstract final class ReportExport {
  /// Pads to two digits for file names.
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// Column headings and widths of the Workers sheet.
  static const _workerHead = <Object>['Worker', 'Tasks given', 'Tasks done', 'Done %', 'Kg packed'];
  static const _workerWidths = [14, 14, 12, 10, 12];

  /// One worker row, or the total row.
  static List<Object> _row(String label, int given, int done, double kg) =>
      [label, given, done, Percent(given == 0 ? 0 : done / given), kg];

  /// The Workers sheet, ending with a total row.
  static Sheet _workers(List<WorkerStat> stats, {required int given, required int done, required double kg}) => Sheet(
        name: 'Workers',
        widths: _workerWidths,
        rows: [
          _workerHead,
          for (final s in stats) _row(s.worker.name, s.given, s.done, s.kg),
          _row('Total', given, done, kg),
        ],
      );

  /// Today's file: every task, then the figures per worker.
  static ReportFile day(List<Worker> workers, List<Task> todayTasks, String? Function(String?) nameOf) {
    final d = AppClock.today();
    return (
      name: 'JVR-day-report-${d.year}-${_two(d.month)}-${_two(d.day)}.xlsx',
      sheets: [
        Sheet(name: 'Tasks', widths: const [10, 24, 16, 8, 12, 10], rows: [
          const ['Order', 'Store', 'Vegetable', 'Kg', 'Worker', 'Status'],
          for (final t in todayTasks)
            [
              '#${t.order.id}',
              t.order.storeName,
              t.item.vegetable,
              t.item.kg,
              nameOf(t.item.workerId) ?? 'Not assigned',
              t.item.packed ? 'Done' : 'Pending',
            ],
        ]),
        _workers(
          ReportService.today(workers, todayTasks),
          given: todayTasks.length,
          done: todayTasks.where((t) => t.item.packed).length,
          kg: ReportService.packedKg(todayTasks),
        ),
      ],
    );
  }

  /// This month's file: figures per worker, then day by day.
  static ReportFile month(List<WorkerStat> stats, List<DayTotal> days) {
    final d = AppClock.today();
    return (
      name: 'JVR-month-report-${d.year}-${_two(d.month)}.xlsx',
      sheets: [
        _workers(
          stats,
          given: stats.fold(0, (s, w) => s + w.given),
          done: stats.fold(0, (s, w) => s + w.done),
          kg: stats.fold(0, (s, w) => s + w.kg),
        ),
        Sheet(name: 'Day by day', widths: const [14, 10, 12], rows: [
          const ['Date', 'Orders', 'Kg packed'],
          for (final t in days) ['${t.date.day}/${t.date.month}/${t.date.year}', t.orders, t.kg],
          ['Total', days.fold<int>(0, (s, t) => s + t.orders), days.fold<int>(0, (s, t) => s + t.kg)],
        ]),
      ],
    );
  }
}
