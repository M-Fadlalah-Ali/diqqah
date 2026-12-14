part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// القوالب والتقارير — ما نصدّره هو ما نستورده (مرآة F-166)
// ═══════════════════════════════════════════════════════════════

/// القالب الفارغ نصاً — يُصدَّر من التطبيق بترميز UTF-8 مع BOM: سطر
/// الترويسة (اسم القالب وإصداره) ثم عناوين الأعمدة الثابتة.
String buildEmptyTemplateCsv(ImportTemplateId id) {
  final template = importTemplateOf(id)!;
  final buffer = StringBuffer(csvUtf8Bom);
  buffer.writeln(template.markerLine);
  buffer.writeln([for (final c in template.columns) csvEscapeField(c.label)]
      .join(importSeparatorComma));
  return buffer.toString();
}

/// تقرير أخطاء الاستيراد CSV — رقم الصف والعمود والقيمة والرمز
/// والوصف والإجراء (§25.5) ببنية تقرير F-166 ذاتها.
String buildImportErrorReportCsv(List<ImportError> errors) {
  final rows = <List<String>>[
    for (final e in errors)
      [
        e.row == 0 ? '—' : '${e.row}',
        e.column == null ? '—' : '${e.column}',
        e.value ?? '—',
        e.dqCode,
        e.description,
        e.suggestedAction,
      ],
  ];
  return buildCsvSnapshot(
    title: 'تقرير أخطاء الاستيراد',
    columns: const [
      'الصف',
      'العمود',
      'القيمة',
      'الرمز',
      'الوصف',
      'الإجراء المقترح',
    ],
    rows: rows,
  );
}

/// تقرير فروق التحديث CSV — المحْدَث والمُترك بسبيه (§25.3.2).
String buildImportDiffReportCsv(List<ImportDifference> differences) {
  final rows = <List<String>>[
    for (final d in differences)
      [
        '${d.row}',
        d.columnLabel,
        d.oldValue,
        d.newValue,
        d.updated ? 'سيُحدَّث' : 'لن يُحدَّث',
        d.note ?? '',
      ],
  ];
  return buildCsvSnapshot(
    title: 'تقرير فروق التحديث — وصفيفات فقط في v1 (د-2)',
    columns: const ['الصف', 'العمود', 'القائم', 'الملف', 'الحكم', 'ملاحظة'],
    rows: rows,
  );
}
