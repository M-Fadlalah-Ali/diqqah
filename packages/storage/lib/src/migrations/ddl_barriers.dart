// مكتبة DDL الحواجز — جزء من مكتبة migrations/ddl.dart
// (دفعة ج2 من الطبقة ب — وثيقة 17 §2-2/§3-ب — تنفيذ 2026-12-08):
// نقل وتنظيم حصراً، لا سلوك جديد ولا تغيير مخطط ولا تغيير
// بالواجهة العامة. كانت خلطة خاصة جزءاً من مكتبة database.dart
// منذ ب2، واليوم جزء من مكتبة ddl.dart الحقيقية المستوردة من
// database.dart حصراً (بلا تصدير — فكل مستورِد لdatabase.dart
// لا يرى شيئاً). دوال هذه المكتبة علوية عامة بمكتبتها بمعامل
// واحد db (DatabaseConnectionUser) — أضيق نقطة وصول تقدم
// customStatement اعتمادها الوحيد.
part of 'ddl.dart';

/// المُشغِّلات الحاجزة والفهارس وجداول المستندات القيدية الثلاثة
/// المؤمِّنة لحواجزها (س97) — منقولة حرفاً من جسد DiqqahDatabase
/// بدفعة ب2 ثم بموضعها هذا بدفعة ج2: الجسد ذاته حرفاً، والفرق
/// الوحيد معامل db الصريح وdb. على customStatement، والنداءات
/// المتقاطعة بين الدوال تمرر db.
  Future<void> createLedgerTriggers(DatabaseConnectionUser db) async {
    const triggers = <String>[
      // س107 (أساس الأخطاء): DROP قبل كل CREATE — إعادة تعريف موثقة
      // (درس v9/v21/v22) تُحدّث نصوص الحواجز المرقّمة DQ على أي قاعدة
      // قائمة عند مرور الترحيلة، وCREATE IF NOT EXISTS وحدها لا
      // تستبدل القائم فبقي الرسالة القديمة بلا رمز.
      'DROP TRIGGER IF EXISTS trg_moves_post_balance',
      'DROP TRIGGER IF EXISTS trg_moves_posted_frozen',
      'DROP TRIGGER IF EXISTS trg_moves_no_delete_posted',
      'DROP TRIGGER IF EXISTS trg_moves_no_direct_posted_insert',
      'DROP TRIGGER IF EXISTS trg_move_lines_frozen_insert',
      'DROP TRIGGER IF EXISTS trg_move_lines_frozen_update',
      'DROP TRIGGER IF EXISTS trg_move_lines_frozen_delete',
      "CREATE TRIGGER trg_moves_post_balance "
          "BEFORE UPDATE ON moves FOR EACH ROW "
          "WHEN NEW.state = 'posted' AND OLD.state <> 'posted' "
          "BEGIN "
          "SELECT RAISE(ABORT, 'قيد غير متوازن: مجموع المدين لا يساوي "
          "مجموع الدائن (DQ-0101)') "
          "WHERE (SELECT COALESCE(SUM(debit_minor),0) FROM move_lines "
          "WHERE move_id = NEW.id) <> "
          "(SELECT COALESCE(SUM(credit_minor),0) FROM move_lines "
          "WHERE move_id = NEW.id); "
          "SELECT RAISE(ABORT, 'قيد مرحّل بأسطر أقل من اثنين (DQ-0102)') "
          "WHERE (SELECT COUNT(*) FROM move_lines WHERE move_id = NEW.id) "
          "< 2; "
          "END",
      "CREATE TRIGGER trg_moves_posted_frozen "
          "BEFORE UPDATE ON moves FOR EACH ROW "
          "WHEN OLD.state = 'posted' AND ("
          "NEW.journal_id IS NOT OLD.journal_id OR "
          "NEW.date_text IS NOT OLD.date_text OR "
          "NEW.state IS NOT OLD.state OR "
          "NEW.number IS NOT OLD.number OR "
          "COALESCE(NEW.narration,'') IS NOT COALESCE(OLD.narration,'') OR "
          "COALESCE(NEW.ref_doc_type,'') IS NOT "
          "COALESCE(OLD.ref_doc_type,'') OR "
          "COALESCE(NEW.ref_doc_id,-1) IS NOT COALESCE(OLD.ref_doc_id,-1) OR "
          "COALESCE(NEW.period_id,-1) IS NOT COALESCE(OLD.period_id,-1)) "
          "BEGIN "
          "SELECT RAISE(ABORT, 'القيد المرحّل لا يعدل — التصحيح بقيد عكس (DQ-0103)'); "
          "END",
      "CREATE TRIGGER trg_moves_no_delete_posted "
          "BEFORE DELETE ON moves FOR EACH ROW "
          "WHEN OLD.state = 'posted' "
          "BEGIN "
          "SELECT RAISE(ABORT, 'القيد المرحّل لا يحذف — التصحيح بقيد عكس (DQ-0104)'); "
          "END",
      // ن-10 (س322 — حاجزا الإدراج): الإدراج المباشر بحالة مرحّلة
      // يتجاوز فحصي التوازن والأسطر معاً (DQ-0101/0102 على UPDATE
      // حصراً) فيبقى قيداً فارغاً «متوازناً» يمر من T1 الدوري أيضاً —
      // والمحرك لا يكتب هكذا أبداً (الحالة تتبدل عبر _postMoveWithinTx
      // وحده) فالباب محصور بالطعن الخارجي وهو عين سيناريو الحواجز
      // المعلن («الدفاع عتاداً»).
      "CREATE TRIGGER trg_moves_no_direct_posted_insert "
          "BEFORE INSERT ON moves FOR EACH ROW "
          "WHEN NEW.state = 'posted' "
          "BEGIN "
          "SELECT RAISE(ABORT, 'قيد مرحّل لا يُدرج مباشرة — الترحيل عبر المحرك وحده (DQ-0108)'); "
          "END",
      "CREATE TRIGGER trg_move_lines_frozen_insert "
          "BEFORE INSERT ON move_lines FOR EACH ROW "
          "WHEN (SELECT state FROM moves WHERE id = NEW.move_id) = 'posted' "
          "BEGIN "
          "SELECT RAISE(ABORT, 'أسطر القيد المرحّل لا تضاف (DQ-0105)'); END",
      "CREATE TRIGGER trg_move_lines_frozen_update "
          "BEFORE UPDATE ON move_lines FOR EACH ROW "
          "WHEN (SELECT state FROM moves WHERE id = NEW.move_id) = 'posted' "
          "BEGIN "
          "SELECT RAISE(ABORT, 'أسطر القيد المرحّل لا تعدل (DQ-0106)'); END",
      "CREATE TRIGGER trg_move_lines_frozen_delete "
          "BEFORE DELETE ON move_lines FOR EACH ROW "
          "WHEN (SELECT state FROM moves WHERE id = OLD.move_id) = 'posted' "
          "BEGIN "
          "SELECT RAISE(ABORT, 'أسطر القيد المرحّل لا تحذف (DQ-0107)'); END",
    ];
    for (final sql in triggers) {
      await db.customStatement(sql);
    }
  }

  /// د0 (س160 — أولى خارطة م4 09 §46): فهرس `move_id` على `move_lines`
  /// — المرشح الموثق س156 صار مخططاً (v29): بلا فهرس يصعد ترحيل
  /// العينة الكبيرة O(N²) بمجموعَي زناد التوازن (DQ-0101/0102) لكل
  /// صف — فحصُ توازن كل قيد يمسح الجدول كله بحثاً عن أسطر قيده —
  /// والفهرس يخفضه إلى بحث بالمؤشر فالترحيل الفردي والإفرادي
  /// والاستيراد الكبير كلها على أداء معلوم. آمن التكرار بـIF NOT
  /// EXISTS (عرف الفهارس الموثقة — درس س86: فهرس @TableIndex يكسر
  /// نداءات createAll المتعددة عبر خطوات الترقية فالعرف
  /// db.customStatement)، ويُبنى من أول إنشاء (onCreate) ومن الترحيلة
  /// v29 لأي قاعدة قائمة أي كان مسار وصولها.
  Future<void> createMoveLinesIndex(DatabaseConnectionUser db) async {
    await db.customStatement('CREATE INDEX IF NOT EXISTS ix_move_lines_move_id '
        'ON move_lines (move_id)');
  }

  /// س215 (الثقل الجذري للبيانات الضخمة — بنود الفهارس المُنفَّذة
  /// بأمر المالك «معالجة الثقل الجذري للبيانات الضخمة (فهارس
  /// واستعلامات الرئيسية)»): كل فهرس هنا يقيّد مساراً حاراً موثقاً
  /// من الشيفرة القائمة نفسها — فحص الثوابت الافتتاحي (T1..T4 و
  /// M1..M3) وأرصدة الحسابات والصناديق وقوائم المستندات وقراءة
  /// أسطرها والأحداث — وقد كان كلها تمسح الجدول كله بلا فهرس
  /// (فهارس القاعدة قبل هذه الدفعة سبعة حصراً) فكانت التكلفة
  /// الجذرية على قاعدة ضخمة O(N×M) في أسوأها (T4: EXISTS لكل
  /// فاتورة على moves بلا فهرس — والقاعدة التجريبية الكبيرة س214:
  /// 3,863 فاتورة على قيودها كانت تكلفة كل فتح). آمنة التكرار كلها
  /// بـIF NOT EXISTS (عرف الفهارس الموثقة — درس س86: فهرس
  /// @TableIndex يكسر نداءات createAll المتعددة عبر خطوات الترقية
  /// فالعرف db.customStatement)، وتُبنى من أول إنشاء (onCreate) ومن
  /// الترحيلة v35 لأي قاعدة قائمة أي كان مسار وصولها.
  Future<void> createHotDataIndexes(DatabaseConnectionUser db) async {
    // الدفتر — رصيد الحساب (accountBalanceOf/postedLedgerLines) وفحص
    // M3 (سطر ذمة على 112/211) ومطابقات الأرصدة كانت تمسح move_lines
    // كاملاً لكل حساب ولا فهرس على account_id أصلاً.
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_move_lines_account ON move_lines (account_id)');
    // أعمار الذمم وفواتير الطرف وفتح ورقة الطرف — بسطر الذمة
    // (party_id) الذي كان بلا فهرس.
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_move_lines_party ON move_lines (party_id)');
    // فحص T4 (كل فاتورة مرحّلة لها قيد): NOT EXISTS لكل فاتورة على
    // moves بربط (ref_doc_type، ref_doc_id) — وكان تمسح moves كاملاً
    // لكل فاتورة مرحّلة فالأولى O(N×M) على القاعدة الضخمة.
    await db.customStatement('CREATE INDEX IF NOT EXISTS ix_moves_ref '
        'ON moves (ref_doc_type, ref_doc_id)');
    // حقائق ما بعد الاستعادة: MAX(date_text) على moves كان مسحاً
    // كاملاً للقيود — والفهرس يجعله قراءة أعلى المؤشر.
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_moves_date_text ON moves (date_text)');
    // أرشيف الفواتير (ترتيب التاريخ الهابط) وحقائق ما بعد الاستعادة
    // (COUNT وMAX(invoice_date) بصيغة is_deleted = 0).
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_invoices_deleted_date ON invoices (is_deleted, invoice_date)');
    // فواتير الطرف (س-147/الذمم والأعمار) — بلا فهرس على party_id.
    await db.customStatement('CREATE INDEX IF NOT EXISTS ix_invoices_party '
        'ON invoices (party_id)');
    // أسطر الفاتورة — أثقل مسارات القراءة (تفاصيل الفاتورة والمردود
    // والحذف والاستيراد WHERE invoice_id) كانت بلا فهرس إطلاقاً.
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_invoice_lines_invoice ON invoice_lines (invoice_id)');
    // حركة الصنف من فواتيره (مطابقة المخزون ومجاميع الأصناف
    // GROUP BY item_id).
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_invoice_lines_item ON invoice_lines (item_id)');
    // حركات المخزون المرتبطة بالمستند (استيفاء الفاتورة وقراءة
    // حركاتها WHERE ref_doc_type/ref_doc_id) — كانت بلا فهرس.
    await db.customStatement('CREATE INDEX IF NOT EXISTS ix_stock_moves_ref '
        'ON stock_moves (ref_doc_type, ref_doc_id)');
    // تاريخ الصنف وحركة منشأه (GROUP BY item_id وإعادة بناء الأرصدة).
    await db.customStatement('CREATE INDEX IF NOT EXISTS ix_stock_moves_item '
        'ON stock_moves (item_id)');
    // رصيد الصندوق (_cashBoxBalanceTx وزناده وفحص M1 لكل صندوق) —
    // كان مسحاً كاملاً لكل صندوق.
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_cash_movements_box ON cash_movements (cash_box_id)');
    // الأحداث أسرع جداول نمواً (لكل عملية صف — 18,814 حدثاً بالقاعدة
    // التجريبية س214) — قراءة آخر تقديم معلق وتاريخ الكيان WHERE
    // entity_type/entity_id ORDER BY event_at كانت تمسح الجدول كله.
    await db.customStatement('CREATE INDEX IF NOT EXISTS ix_events_entity '
        'ON events (entity_type, entity_id, event_at)');
    // حقائق ما بعد الاستعادة: MAX(voucher_date) على السندات.
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_vouchers_date ON vouchers (voucher_date)');
    // أسطر المستندات الأخرى — بنمط أسطر الفاتورة ذاته (قراءة
    // التفاصيل WHERE doc_id بلا فهرس).
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_stock_transfer_lines_doc ON stock_transfer_lines (transfer_id)');
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_stock_count_lines_doc ON stock_count_lines (count_id)');
    await db.customStatement('CREATE INDEX IF NOT EXISTS '
        'ix_assembly_lines_doc ON assembly_lines (assembly_id)');
  }

/// المُشغِّلات الحواجز لجداول الفواتير — الحاجز الثاني المختبَر بعد فحص
/// المحرك (07 §2.2 نمط D-067): منع سالب المخزون والصندوق، تجميد لقطات
/// الحركات، تجميد الفاتورة المرحّلة وأسطرها، ومنع حذفها (05 §7-4).
Future<void> createInvoiceTriggers(DatabaseConnectionUser db) async {
  const triggers = <String>[
    // س107: إعادة تعريف موثقة (درس v9/v21/v22) — DROP قبل CREATE
    // لتحديث نصوص الحواجز المرقّمة DQ على أي مسار.
    'DROP TRIGGER IF EXISTS trg_stock_balances_no_negative',
    'DROP TRIGGER IF EXISTS trg_stock_balances_no_negative_insert',
    'DROP TRIGGER IF EXISTS trg_stock_moves_frozen_update',
    'DROP TRIGGER IF EXISTS trg_stock_moves_no_delete',
    'DROP TRIGGER IF EXISTS trg_cash_no_negative',
    'DROP TRIGGER IF EXISTS trg_cash_movements_no_delete',
    'DROP TRIGGER IF EXISTS trg_invoices_posted_frozen',
    'DROP TRIGGER IF EXISTS trg_invoice_lines_frozen_insert',
    'DROP TRIGGER IF EXISTS trg_invoice_lines_frozen_update',
    'DROP TRIGGER IF EXISTS trg_invoice_lines_frozen_delete',
    'DROP TRIGGER IF EXISTS trg_invoices_no_delete_posted',
    "CREATE TRIGGER trg_stock_balances_no_negative "
        "BEFORE UPDATE ON stock_balances FOR EACH ROW "
        "WHEN NEW.qty_base < 0 OR NEW.total_value_minor < 0 "
        "BEGIN "
        "SELECT RAISE(ABORT, 'رصيد مخزون سالب مرفوض — منع السالب (DQ-0201)'); "
        "END",
    // ن-08 (س322 — حاجزا الإدراج): مسار الإدراج الأول لصف رصيد كان
    // بلا أي حاجز (المحرك يكتب INSERT .. ON CONFLICT DO UPDATE فمحفز
    // التحديث يحرس المسار المتصادم وحده) — إدراج خام سالب كان ينجح
    // كتابةً ولا يكشفه إلا T2 الدوري. بالنص ذاته عينه (عرف الدفاع
    // عتاداً).
    //
    // درس البوابة (اختبار ن-07 تشغيلياً): SQLite يُفعّل BEFORE INSERT
    // **قبل** فحص التصادم — فصيغة WHEN الحرفية بالسالب وحدها كانت
    // سترفض كل بيع (المحرك يكتب الفرق سالباً بالتصميم: بيع 4 = سطر
    // إدراج -4 يتصادم مع الرصيد القائم فيمر إلى DO UPDATE المحروس).
    // الحارس الصحيح: الرفض حين يكون السالب رصيدَ الصف الجديد نفسه
    // (لا صف قائماً يتصادم معه) — والفارق المتصادم يبقى على عهدة
    // محفز UPDATE بفحص الرصيد النهائي.
    "CREATE TRIGGER trg_stock_balances_no_negative_insert "
        "BEFORE INSERT ON stock_balances FOR EACH ROW "
        "WHEN (NEW.qty_base < 0 OR NEW.total_value_minor < 0) "
        "AND NOT EXISTS (SELECT 1 FROM stock_balances "
        "WHERE item_id = NEW.item_id "
        "AND warehouse_id = NEW.warehouse_id) "
        "BEGIN "
        "SELECT RAISE(ABORT, 'رصيد مخزون سالب مرفوض — منع السالب (DQ-0201)'); "
        "END",
    // حركة المخزون لقطة تاريخية لا تعدل ولا تحذف (F-140/05 §7-4)
    "CREATE TRIGGER trg_stock_moves_frozen_update "
        "BEFORE UPDATE ON stock_moves FOR EACH ROW "
        "BEGIN "
        "SELECT RAISE(ABORT, 'حركة المخزون لقطة لا تعدل (DQ-0202)'); END",
    "CREATE TRIGGER trg_stock_moves_no_delete "
        "BEFORE DELETE ON stock_moves FOR EACH ROW "
        "BEGIN "
        "SELECT RAISE(ABORT, 'حركة المخزون لا تحذف (DQ-0203)'); END",
    // منع سالب الصندوق (05 §7-2/س8) — الرصيد = الافتتاحي + الداخل − الخارج
    "CREATE TRIGGER trg_cash_no_negative "
        "BEFORE INSERT ON cash_movements FOR EACH ROW "
        "WHEN NEW.kind = 'out' AND ("
        "(SELECT COALESCE(opening_balance_base_minor, 0) FROM cash_boxes "
        " WHERE id = NEW.cash_box_id)"
        " + (SELECT COALESCE(SUM(CASE WHEN kind = 'in' THEN "
        "amount_base_minor ELSE -amount_base_minor END), 0) "
        "FROM cash_movements WHERE cash_box_id = NEW.cash_box_id)"
        " - NEW.amount_base_minor < 0) "
        "BEGIN "
        "SELECT RAISE(ABORT, 'رصيد الصندوق لا يكفي — منع السالب الموحد "
        "(DQ-0301)'); END",
    // حركة الصندوق لقطة لا تحذف (05 §7-4)
    "CREATE TRIGGER trg_cash_movements_no_delete "
        "BEFORE DELETE ON cash_movements FOR EACH ROW "
        "BEGIN "
        "SELECT RAISE(ABORT, 'حركة الصندوق لا تحذف (DQ-0302)'); END",
    // تجميد الفاتورة المرحّلة — حقولها المالية لا تعدل (05 §4.1/F-052)
    // والحالة تُدار بالمحرك (الجزئية/المدفوعة مشتقة بالسندات دفعة 5)
    "CREATE TRIGGER trg_invoices_posted_frozen "
        "BEFORE UPDATE ON invoices FOR EACH ROW "
        "WHEN OLD.state IN ('posted', 'paid', 'partially_paid') AND ("
        "NEW.kind IS NOT OLD.kind OR "
        "NEW.number IS NOT OLD.number OR "
        "COALESCE(NEW.party_id,-1) IS NOT COALESCE(OLD.party_id,-1) OR "
        "COALESCE(NEW.cash_box_id,-1) IS NOT COALESCE(OLD.cash_box_id,-1) OR "
        "COALESCE(NEW.warehouse_id,-1) IS NOT COALESCE(OLD.warehouse_id,-1) OR "
        "NEW.invoice_date IS NOT OLD.invoice_date OR "
        "NEW.currency_id IS NOT OLD.currency_id OR "
        "NEW.fx_rate IS NOT OLD.fx_rate OR "
        "NEW.discount_rate IS NOT OLD.discount_rate OR "
        // v42 (س275/D-298): خصم الفاتورة المبلغ مجمد كنسبته.
        "COALESCE(NEW.discount_fixed_doc_minor,-1) IS NOT "
        "COALESCE(OLD.discount_fixed_doc_minor,-1) OR "
        "NEW.subtotal_doc_minor IS NOT OLD.subtotal_doc_minor OR "
        "NEW.discount_doc_minor IS NOT OLD.discount_doc_minor OR "
        "NEW.total_doc_minor IS NOT OLD.total_doc_minor OR "
        "NEW.total_base_minor IS NOT OLD.total_base_minor OR "
        // v44 (الموجة 6 الدفعة 3/ب — D-314): ضريبة المستند بجملته
        // مجمدة كإجماليه — الحساب الرئيسي الواحد يقرأ لقطتها.
        "COALESCE(NEW.tax_doc_minor,-1) IS NOT "
        "COALESCE(OLD.tax_doc_minor,-1) OR "
        "COALESCE(NEW.tax_base_minor,-1) IS NOT "
        "COALESCE(OLD.tax_base_minor,-1) OR "
        // v45 (الموجة 6 الدفعة 3/ج — D-308): شريحة التسعير المختارة
        // بترويسة المستند مجمدة بترحيله — سجلُّه أيُّ شريحة سعّرته.
        "COALESCE(NEW.price_tier_id,-1) IS NOT "
        "COALESCE(OLD.price_tier_id,-1) OR "
        "COALESCE(NEW.move_id,-1) IS NOT COALESCE(OLD.move_id,-1) OR "
        "COALESCE(NEW.original_invoice_id,-1) IS NOT "
        "COALESCE(OLD.original_invoice_id,-1)) "
        "BEGIN "
        "SELECT RAISE(ABORT, 'الفاتورة المرحّلة لا تعدل — التصحيح بمردود "
        "(DQ-0204)'); END",
    // أسطر الفاتورة تجمد بلحظة الترحيل (نمط أسطر القيود F-055)
    "CREATE TRIGGER trg_invoice_lines_frozen_insert "
        "BEFORE INSERT ON invoice_lines FOR EACH ROW "
        "WHEN (SELECT state FROM invoices WHERE id = NEW.invoice_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر الفاتورة المرحّلة لا تضاف (DQ-0205)'); END",
    // v13 (D-131): الصيغة المحدّثة لحرس تجميد أسطر المرحّل — تجميد
    // الحقول المالية والبنيوية حصراً فيسمح تحديث علم التسليم
    // (delivered) والمورد المسؤول (supplier_party_id) على السطر
    // المرحّل — تحديث جزئي موثق لعلم عمل لا محاسبة بلا فك إقفال،
    // وأي مساس بمال السطر يرفض كما كان.
    // v21 (الدفعة 30/س-10): لقطة الوحدة unit_level_id ضمن المجمدة —
    // القائمة القديمة من المشغل تعاد بناؤها DROP+CREATE بالترحيلة
    // لأن CREATE IF NOT EXISTS لا تستبدل المشغل القائم.
    "CREATE TRIGGER trg_invoice_lines_frozen_update "
        "BEFORE UPDATE ON invoice_lines FOR EACH ROW "
        "WHEN (SELECT state FROM invoices WHERE id = OLD.invoice_id) "
        "<> 'draft' AND ("
        "OLD.invoice_id IS NOT NEW.invoice_id OR "
        "OLD.item_id IS NOT NEW.item_id OR "
        "OLD.unit_id IS NOT NEW.unit_id OR "
        "OLD.factor_at_entry IS NOT NEW.factor_at_entry OR "
        "COALESCE(OLD.unit_level_id,-1) IS NOT "
        "COALESCE(NEW.unit_level_id,-1) OR "
        "OLD.qty IS NOT NEW.qty OR "
        "OLD.qty_base IS NOT NEW.qty_base OR "
        "OLD.unit_price_minor IS NOT NEW.unit_price_minor OR "
        "OLD.discount_minor IS NOT NEW.discount_minor OR "
        "OLD.tax_rate IS NOT NEW.tax_rate OR "
        "OLD.line_total_doc_minor IS NOT NEW.line_total_doc_minor OR "
        "OLD.line_total_base_minor IS NOT NEW.line_total_base_minor OR "
        // v44 (الموجة 6 الدفعة 3/ب — D-307/D-314): ضريبة السطر بمبلغها
        // مجمدة كنسبتها — لقطة السطر الخاضعة بالكشوف.
        "COALESCE(OLD.tax_doc_minor,-1) IS NOT "
        "COALESCE(NEW.tax_doc_minor,-1) OR "
        "COALESCE(OLD.tax_base_minor,-1) IS NOT "
        "COALESCE(NEW.tax_base_minor,-1)) "
        "BEGIN SELECT RAISE(ABORT, 'أسطر الفاتورة المرحّلة لا تعدل (DQ-0206)'); END",
    "CREATE TRIGGER trg_invoice_lines_frozen_delete "
        "BEFORE DELETE ON invoice_lines FOR EACH ROW "
        "WHEN (SELECT state FROM invoices WHERE id = OLD.invoice_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر الفاتورة المرحّلة لا تحذف (DQ-0207)'); END",
    // الفاتورة المرحّلة لا تحذف — التصحيح بمردود (05 §4.1/§7-4)
    "CREATE TRIGGER trg_invoices_no_delete_posted "
        "BEFORE DELETE ON invoices FOR EACH ROW "
        "WHEN OLD.state <> 'draft' "
        "BEGIN "
        "SELECT RAISE(ABORT, 'الفاتورة المرحّلة لا تحذف — التصحيح بمردود (DQ-0208)'); "
        "END",
  ];
  for (final sql in triggers) {
    await db.customStatement(sql);
  }
}

/// جداول الدفعة 24 — تحويل الأصناف بين مستودعات (س-18/F-045 أولى م2):
/// جدولان جديدان خالصان ببنية اصطلاح «كل جدول» (D-055) — الرأس بلا
/// مسودة أصلاً (يُنشأ مرحّلاً فالرفض قبل الكتابة حصراً — س-18: لا ذمة
/// ولا صندوق في التحويل فلا مسودة تحتاجها)، وأسطره بلقطة كلفة السطر.
/// والمُشغِّلات الحواجز بنمط لقطات الحركات (F-140): التحويل المرحّل
/// لقطة تاريخية لا تعدل ولا تحذف — والحركات الخلفية مرجعيتها إليه
/// فتجريدها تعني فقد أثر التدقيق (07 §2.3).
Future<void> createTransferTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "stock_transfers" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"transfer_date" TEXT NOT NULL, '
        '"from_warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"to_warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"narration" TEXT NULL, '
        '"state" TEXT NOT NULL DEFAULT \'posted\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "stock_transfer_lines" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"transfer_id" INTEGER NOT NULL REFERENCES stock_transfers(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // الحاجز — تجميد الرأس (نمط trg_stock_moves_frozen_update/F-140)
    // س107: إعادة تعريف موثقة — DROP قبل CREATE لتحديث الرموز DQ.
    'DROP TRIGGER IF EXISTS trg_stock_transfers_frozen_update',
    'DROP TRIGGER IF EXISTS trg_stock_transfers_frozen_delete',
    'DROP TRIGGER IF EXISTS trg_stock_transfer_lines_frozen_update',
    'DROP TRIGGER IF EXISTS trg_stock_transfer_lines_frozen_delete',
    'CREATE TRIGGER trg_stock_transfers_frozen_update '
        'BEFORE UPDATE ON stock_transfers FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'تحويل المستودعات لقطة تاريخية — لا تعديل "
        "(DQ-0401)'); "
        'END',
    'CREATE TRIGGER trg_stock_transfers_frozen_delete '
        'BEFORE DELETE ON stock_transfers FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'تحويل المستودعات لا يُحذف — لقطة تاريخية "
        'والعكس بمردود لا بحذف (DQ-0402)\'); '
        'END',
    'CREATE TRIGGER trg_stock_transfer_lines_frozen_update '
        'BEFORE UPDATE ON stock_transfer_lines FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'سطر التحويل لقطة تاريخية — لا تعديل (DQ-0403)'); "
        'END',
    'CREATE TRIGGER trg_stock_transfer_lines_frozen_delete '
        'BEFORE DELETE ON stock_transfer_lines FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'سطر التحويل لا يُحذف — لقطة تاريخية (DQ-0404)'); "
        'END',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// جداول الدفعة 25 — الجرد وتسوياته (س-19/F-046 ثاني م2):
/// جلسة عدّ بحالتين «جارٍ/مرحّل» تُنشأ مفتوحةً تُحفظ عدّاتها متكرراً ثم
/// تُرحَّل بترحيلة واحدة — لا مسودة قيدية: الجلسة وثيقة عدّ والمحاسبة
/// لحظة الترحيل حصراً. الرأس بنطاقه (كل الأصناف أو مجموعة تصنيف) وأسطره
/// مزروعة آلياً من أرصدة المستودع داخل النطاق، والفرق والقيمة لقطة
/// الترحيل (المحسوبة ضد الأرصدة الآنية لا لقطة عدّ قديم) لا مكتوبة
/// أثناء العدّ. المُشغِّلات: تجميد المرحّل نمط F-140 (الجلسة المرحّلة
/// وأسطرها لقطة تاريخية لا تعدل ولا تحذف)، وحاجز الفترة المقفلة من
/// createClosingTriggers (الجلسة تُرحّل قيداً محاسبياً فالتاريخ تحكمه
/// الفترة خلافاً للتحويل بلا قيد).
Future<void> createCountTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "stock_counts" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"count_date" TEXT NOT NULL, '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"scope" TEXT NOT NULL, '
        '"scope_category" TEXT NULL, '
        '"narration" TEXT NULL, '
        '"state" TEXT NOT NULL DEFAULT \'open\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "stock_count_lines" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"count_id" INTEGER NOT NULL REFERENCES stock_counts(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        // العدّة null = لم يُعدّ بعد — والصفر عدّ شرعي «الرف فارغ».
        '"counted_qty_base" INTEGER NULL, '
        // س115: لقطة العدّ بالتعبئة (نمط v25/v21) — والغائب عدّ بالأساسية.
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        // لقطة الترحيل: رصيد النظام الآني والفرق واتجاهه وقيمته وتكلفتها.
        '"system_qty_base" INTEGER NULL, '
        '"diff_qty_base" INTEGER NULL, '
        '"direction" TEXT NULL, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // الصنف الواحد سطراً واحداً بالجلسة (نمط D-183) — حاجز قاعدة فوق المجال
    'CREATE UNIQUE INDEX IF NOT EXISTS ux_stock_count_lines_session_item '
        'ON stock_count_lines (count_id, item_id)',
    // الحاجز — تجميد الجلسة المرحّلة (نمط trg_stock_transfers_frozen/F-140)
    // س107: إعادة تعريف موثقة — DROP قبل CREATE لتحديث الرموز DQ.
    'DROP TRIGGER IF EXISTS trg_stock_counts_frozen_update',
    'DROP TRIGGER IF EXISTS trg_stock_counts_frozen_delete',
    'DROP TRIGGER IF EXISTS trg_stock_count_lines_frozen_update',
    'DROP TRIGGER IF EXISTS trg_stock_count_lines_frozen_delete',
    'CREATE TRIGGER trg_stock_counts_frozen_update '
        'BEFORE UPDATE ON stock_counts FOR EACH ROW '
        "WHEN OLD.state = 'posted' "
        'BEGIN '
        "SELECT RAISE(ABORT, 'جلسة الجرد المرحّلة لقطة تاريخية — لا تعديل "
        "(DQ-0405)'); "
        'END',
    'CREATE TRIGGER trg_stock_counts_frozen_delete '
        'BEFORE DELETE ON stock_counts FOR EACH ROW '
        "WHEN OLD.state = 'posted' "
        'BEGIN '
        "SELECT RAISE(ABORT, 'جلسة الجرد المرحّلة لا تحذف — لقطة تاريخية "
        'وتسويتها بمردود لا بحذف (DQ-0406)\'); '
        'END',
    // أسطر الجلسة تتجمد لحظة ترحيل رأسها — والجارٍ حر العدّ المتكرر
    'CREATE TRIGGER trg_stock_count_lines_frozen_update '
        'BEFORE UPDATE ON stock_count_lines FOR EACH ROW '
        "WHEN (SELECT state FROM stock_counts WHERE id = NEW.count_id) = "
        "'posted' "
        'BEGIN '
        "SELECT RAISE(ABORT, 'سطر جلسة مرحّلة لقطة تاريخية — لا تعديل (DQ-0407)'); "
        'END',
    'CREATE TRIGGER trg_stock_count_lines_frozen_delete '
        'BEFORE DELETE ON stock_count_lines FOR EACH ROW '
        "WHEN (SELECT state FROM stock_counts WHERE id = OLD.count_id) = "
        "'posted' "
        'BEGIN '
        "SELECT RAISE(ABORT, 'سطر جلسة مرحّلة لا يحذف — لقطة تاريخية (DQ-0408)'); "
        'END',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// المُشغِّلات الحواجز للطلبات — الحاجز الثاني بعد فحص المحرك (07 §2.2):
/// الأسطر تجمّد بلحظة التأكيد (نمط أسطر الفواتير حرفاً)، والرأس
/// المؤكد لا يعدل إلا بتغيير الحالة (فالانتقالات وحدها مسموحة وهي
/// بيد المحرك)، والانتقالات المحروسة بالحرس الصريح، والمؤكد لا يحذف
/// (الإلغاء هو الطريق — DQ-0704).
Future<void> createOrderTriggers(DatabaseConnectionUser db) async {
  const triggers = <String>[
    // س107: إعادة تعريف موثقة (درس v9/v21) — DROP قبل CREATE فتُحدَّث
    // النصوص المرقّمة على أي مسار إنشاء.
    'DROP TRIGGER IF EXISTS trg_order_lines_frozen_insert',
    'DROP TRIGGER IF EXISTS trg_order_lines_frozen_update',
    'DROP TRIGGER IF EXISTS trg_order_lines_frozen_delete',
    'DROP TRIGGER IF EXISTS trg_orders_frozen',
    'DROP TRIGGER IF EXISTS trg_orders_transition_guard',
    'DROP TRIGGER IF EXISTS trg_orders_no_delete',
    "CREATE TRIGGER trg_order_lines_frozen_insert "
        "BEFORE INSERT ON order_lines FOR EACH ROW "
        "WHEN (SELECT state FROM orders WHERE id = NEW.order_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر الأمر مجمّدة — لا تضاف بعد "
        "التأكيد (DQ-0701)'); END",
    "CREATE TRIGGER trg_order_lines_frozen_update "
        "BEFORE UPDATE ON order_lines FOR EACH ROW "
        "WHEN (SELECT state FROM orders WHERE id = OLD.order_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر الأمر مجمّدة — لا تعدل بعد "
        "التأكيد (DQ-0701)'); END",
    "CREATE TRIGGER trg_order_lines_frozen_delete "
        "BEFORE DELETE ON order_lines FOR EACH ROW "
        "WHEN (SELECT state FROM orders WHERE id = OLD.order_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر الأمر مجمّدة — لا تحذف بعد "
        "التأكيد (DQ-0701)'); END",
    // الرأس المؤكد مجمّد — أي تحديث لا يغيّر الحالة مرفوض (الانتقالات
    // وحدها تمر وهي بيد المحرك بفحصه المزدوج)
    "CREATE TRIGGER trg_orders_frozen "
        "BEFORE UPDATE ON orders FOR EACH ROW "
        "WHEN OLD.state <> 'draft' AND NEW.state = OLD.state "
        "BEGIN SELECT RAISE(ABORT, 'الأمر المؤكد مجمّد — لا تعديل إلا "
        "بتغيير الحالة (DQ-0702)'); END",
    // الانتقالات المحروسة (07 §1.2): لا رجوع من الطرفين النهائيين
    // ولا قفزة من المسودة للإغلاق مباشرة
    "CREATE TRIGGER trg_orders_transition_guard "
        "BEFORE UPDATE ON orders FOR EACH ROW "
        "WHEN (OLD.state IN ('closed', 'cancelled') AND "
        "NEW.state <> OLD.state) OR (OLD.state = 'draft' AND "
        "NEW.state = 'closed') "
        "BEGIN SELECT RAISE(ABORT, 'انتقال حالة الأمر غير مسموح "
        "(DQ-0703)'); END",
    // المؤكد لا يحذف — الإلغاء هو الطريق (نمط «منع حذف المرحّل»)
    "CREATE TRIGGER trg_orders_no_delete "
        "BEFORE DELETE ON orders FOR EACH ROW "
        "WHEN OLD.state <> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'الأمر المؤكد لا يحذف — ألغه (DQ-0704)'); "
        "END",
  ];
  for (final sql in triggers) {
    await db.customStatement(sql);
  }
}

/// س246 — المُشغِّلات الحواجز للعروض (docs/21 §2 بأربع قواعدها — بنمط
/// الطلبات حرفاً): الأسطر تجمّد بلحظة الإرسال (قاعدة 2: ما خرج للطرف
/// لا يُمسّ)، والرأس المُرسل وما بعده لا يعدل إلا بتغيير الحالة
/// (الانتقالات وحدها تمر وهي بيد المحرك بفحصه المزدوج)، والانتقالات
/// محروسة (قاعدة 1: لا انتقال إلا أماماً ولا تحويل إلا بعد قبول)،
/// وما خرج لا يُحذف (المسودة وحدها — الإلغاء للمرسَل هو الرفض أو
/// الانتهاء لا الحذف).
Future<void> createQuotationTriggers(DatabaseConnectionUser db) async {
  const triggers = <String>[
    // س107: إعادة تعريف موثقة — DROP قبل CREATE فتُحدَّث النصوص على
    // أي مسار إنشاء.
    'DROP TRIGGER IF EXISTS trg_quotation_lines_frozen_insert',
    'DROP TRIGGER IF EXISTS trg_quotation_lines_frozen_update',
    'DROP TRIGGER IF EXISTS trg_quotation_lines_frozen_delete',
    'DROP TRIGGER IF EXISTS trg_quotations_frozen',
    'DROP TRIGGER IF EXISTS trg_quotations_transition_guard',
    'DROP TRIGGER IF EXISTS trg_quotations_no_delete',
    "CREATE TRIGGER trg_quotation_lines_frozen_insert "
        "BEFORE INSERT ON quotation_lines FOR EACH ROW "
        "WHEN (SELECT state FROM quotations WHERE id = NEW.quotation_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر العرض مجمّدة — لا تضاف بعد "
        "الإرسال (DQ-0901)'); END",
    "CREATE TRIGGER trg_quotation_lines_frozen_update "
        "BEFORE UPDATE ON quotation_lines FOR EACH ROW "
        "WHEN (SELECT state FROM quotations WHERE id = OLD.quotation_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر العرض مجمّدة — لا تعدل بعد "
        "الإرسال (DQ-0901)'); END",
    "CREATE TRIGGER trg_quotation_lines_frozen_delete "
        "BEFORE DELETE ON quotation_lines FOR EACH ROW "
        "WHEN (SELECT state FROM quotations WHERE id = OLD.quotation_id) "
        "<> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'أسطر العرض مجمّدة — لا تحذف بعد "
        "الإرسال (DQ-0901)'); END",
    // الرأس المُرسل وما بعده مجمّد — أي تحديث لا يغيّر الحالة مرفوض
    // (الانتقالات وحدها تمر وهي بيد المحرك بفحصه المزدوج).
    "CREATE TRIGGER trg_quotations_frozen "
        "BEFORE UPDATE ON quotations FOR EACH ROW "
        "WHEN OLD.state <> 'draft' AND NEW.state = OLD.state "
        "BEGIN SELECT RAISE(ABORT, 'العرض المُرسل مجمّد — لا تعديل إلا "
        "بتغيير الحالة (DQ-0902)'); END",
    // الانتقالات المحروسة (قاعدة 1): لا رجوع من الأطراف النهائية ولا
    // قفزة تتجاوز الأمام — لا إرسال لغير المسودة ولا قبول لغير المرسل
    // ولا تحويل إلا بعد قبول. س421 (ب — جذر مكتشف): البند الأول كان
    // «OLD = draft AND NEW <> sent» يرفض البقاء مسودة فيكسر تعديل
    // المسودة كله (قاعدة 2: المسودة وحدها حرة التحرير — كُشف بجولة v56
    // الحمراء) — فأُضيف شرطُ تغيّر الحالة: المسودة تبقى مسودة (تعديل)
    // أو تصعد إلى المُرسَل وحدها، وما عداهما رفض — عين زناد الأوامر
    // القائم حرفاً (لا قفزة من المسودة للنهايات).
    "CREATE TRIGGER trg_quotations_transition_guard "
        "BEFORE UPDATE ON quotations FOR EACH ROW "
        "WHEN (OLD.state IN ('rejected', 'expired', 'converted') AND "
        "NEW.state <> OLD.state) OR "
        "(OLD.state = 'draft' AND NEW.state <> OLD.state AND "
        "NEW.state <> 'sent') OR "
        "(OLD.state = 'sent' AND NEW.state NOT IN "
        "('accepted', 'rejected', 'expired')) OR "
        "(OLD.state = 'accepted' AND NEW.state <> 'converted') "
        "BEGIN SELECT RAISE(ABORT, 'انتقال حالة العرض غير مسموح "
        "(DQ-0903)'); END",
    // ما خرج للطرف لا يُحذف — المسودة وحدها (قاعدة 2).
    "CREATE TRIGGER trg_quotations_no_delete "
        "BEFORE DELETE ON quotations FOR EACH ROW "
        "WHEN OLD.state <> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'العرض المُرسل لا يحذف — الرفض "
        "والانتهاء والتحويل نهاياته (DQ-0904)'); END",
  ];
  for (final sql in triggers) {
    await db.customStatement(sql);
  }
}

/// جدولا إذني المخزون وأسطرهما (F-209/F-210 — الدفعة 26 س85/D-189):
/// أربعة جداول خالصة بنمط v15/v16 (آمنة التكرار بـIF NOT EXISTS) —
/// الرأس مرحّل فوراً (state 'posted' ثابت — بلا مسودة نمط س-18:
/// الإذن فعل آني والرفض قبل الكتابة حصراً) بسببه النصي الإلزامي
/// وحساب المقابل القابل للتغيير (43/596 افتراضاً — 03 §4) ومُشغّلات
/// تجميد المرحّل نمط F-140 (لقطة تاريخية لا تعدل ولا تحذف — والعكس
/// بمردود لا بحذف). الإذنان سابع وثامن المستندات القيدية (حاجزا
/// الفترة بcreateClosingTriggers).
Future<void> createMovementDocTables(DatabaseConnectionUser db) async {
  // (الجدول، عمود التاريخ، جدول الأسطر) — عرف أسطر المستندات: مفرد
  // الجذع كـ stock_transfer_lines وstock_count_lines (05 §117).
  const docTables = <(String, String, String)>[
    ('stock_receipts', 'receipt_date', 'stock_receipt_lines'),
    ('stock_issues', 'issue_date', 'stock_issue_lines'),
  ];
  final statements = <String>[
    for (final (table, dateColumn, linesTable) in docTables) ...[
      // س107: إعادة تعريف موثقة — DROP قبل CREATE لتحديث الرموز DQ.
      'DROP TRIGGER IF EXISTS trg_${table}_frozen_update',
      'DROP TRIGGER IF EXISTS trg_${table}_frozen_delete',
      'DROP TRIGGER IF EXISTS trg_${linesTable}_frozen_update',
      'DROP TRIGGER IF EXISTS trg_${linesTable}_frozen_delete',
      'CREATE TABLE IF NOT EXISTS "$table" ('
          '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
          '"number" TEXT NOT NULL DEFAULT \'\', '
          '"$dateColumn" TEXT NOT NULL, '
          '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
          '"reason" TEXT NOT NULL, '
          '"counter_account_id" INTEGER NOT NULL REFERENCES accounts(id), '
          '"narration" TEXT NULL, '
          '"state" TEXT NOT NULL DEFAULT \'posted\', '
          '"uuid" TEXT NOT NULL, '
          '"created_at" INTEGER NOT NULL DEFAULT 0, '
          '"updated_at" INTEGER NOT NULL DEFAULT 0, '
          '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
      'CREATE TABLE IF NOT EXISTS "$linesTable" ('
          '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
          '"doc_id" INTEGER NOT NULL REFERENCES $table(id), '
          '"item_id" INTEGER NOT NULL REFERENCES items(id), '
          '"qty_base" INTEGER NOT NULL, '
          '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
          '"qty_doc" INTEGER NULL, '
          '"factor_at_entry" INTEGER NULL, '
          '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
          '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
          '"uuid" TEXT NOT NULL, '
          '"created_at" INTEGER NOT NULL DEFAULT 0, '
          '"updated_at" INTEGER NOT NULL DEFAULT 0, '
          '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
      // الحاجز — تجميد الرأس المرحّل (نمط F-140؛ الرأس مرحّل دائماً
      // فالحاجز بلا شرط حالة)
      'CREATE TRIGGER IF NOT EXISTS trg_${table}_frozen_update '
          'BEFORE UPDATE ON $table FOR EACH ROW '
          'BEGIN '
          "SELECT RAISE(ABORT, 'إذن المخزون المرحّل لقطة تاريخية — لا تعديل "
          "(DQ-0501)'); "
          'END',
      'CREATE TRIGGER IF NOT EXISTS trg_${table}_frozen_delete '
          'BEFORE DELETE ON $table FOR EACH ROW '
          'BEGIN '
          "SELECT RAISE(ABORT, 'إذن المخزون المرحّل لا يُحذف — لقطة "
          'تاريخية والعكس بمردود لا بحذف (DQ-0502)\'); '
          'END',
      'CREATE TRIGGER IF NOT EXISTS trg_${linesTable}_frozen_update '
          'BEFORE UPDATE ON $linesTable FOR EACH ROW '
          'BEGIN '
          "SELECT RAISE(ABORT, 'سطر إذن المخزون لقطة تاريخية — لا تعديل (DQ-0503)'); "
          'END',
      'CREATE TRIGGER IF NOT EXISTS trg_${linesTable}_frozen_delete '
          'BEFORE DELETE ON $linesTable FOR EACH ROW '
          'BEGIN '
          "SELECT RAISE(ABORT, 'سطر إذن المخزون لا يُحذف — لقطة تاريخية (DQ-0504)'); "
          'END',
    ],
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// المُشغِّلات الحواجز لجداول السندات — الحاجز الثاني المختبَر بعد فحص
/// المحرك (نمط D-067): تجميد السند المرحّل وصفوف مطابقاته ومستندَي
/// التحويل والتسوية، ومنع حذف المرحّل، ومنع مطابقة فاتورة مسودة،
/// وتوسعة حاجز سالب الصندوق لتشمل الخروج بالتحويل (D-083 معروض).
Future<void> createVoucherTriggers(DatabaseConnectionUser db) async {
  const triggers = <String>[
    // توسيع حاجز سالب الصندوق (05 §7-2): الخروج بالتحويل خروج فعلي من
    // الصندوق يقبضه الحاجز ذاته — والداخل بالتحويل دخول لا حاجز عليه.
    // إعادة تعريف موثقة للنسخة المجرَّبة بشرط أوسع وتوازن يشمل transfer_in.
    // س107: DROP قبل CREATE لتحديث الرموز DQ على الحواجز كلها
    // (إعادة تعريف موثقة — درس v9/v21/v22).
    'DROP TRIGGER IF EXISTS trg_cash_no_negative',
    'DROP TRIGGER IF EXISTS trg_vouchers_posted_frozen',
    'DROP TRIGGER IF EXISTS trg_vouchers_no_delete_posted',
    'DROP TRIGGER IF EXISTS trg_voucher_allocations_frozen_insert',
    'DROP TRIGGER IF EXISTS trg_voucher_allocations_frozen_update',
    'DROP TRIGGER IF EXISTS trg_voucher_allocations_frozen_delete',
    'DROP TRIGGER IF EXISTS trg_voucher_allocations_no_draft_invoice',
    'DROP TRIGGER IF EXISTS trg_box_transfers_posted_frozen',
    'DROP TRIGGER IF EXISTS trg_box_transfers_no_delete_posted',
    'DROP TRIGGER IF EXISTS trg_cash_adjustments_posted_frozen',
    'DROP TRIGGER IF EXISTS trg_cash_adjustments_no_delete_posted',
    "CREATE TRIGGER trg_cash_no_negative "
        "BEFORE INSERT ON cash_movements FOR EACH ROW "
        "WHEN NEW.kind IN ('out', 'transfer_out') AND ("
        "(SELECT COALESCE(opening_balance_base_minor, 0) FROM cash_boxes "
        " WHERE id = NEW.cash_box_id)"
        " + (SELECT COALESCE(SUM(CASE WHEN kind IN ('in', 'transfer_in', "
        "'reval_in') "
        "THEN amount_base_minor ELSE -amount_base_minor END), 0) "
        "FROM cash_movements WHERE cash_box_id = NEW.cash_box_id)"
        " - NEW.amount_base_minor < 0) "
        "BEGIN "
        "SELECT RAISE(ABORT, 'رصيد الصندوق لا يكفي — منع السالب الموحد "
        "(DQ-0301)'); END",
    // تجميد السند المرحّل — ما رُحّل لا يعدل (07 §1.3/05 §7-4) والتصحيح
    // بمطابقة تكميلية (س-12) أو مستند معاكس
    "CREATE TRIGGER IF NOT EXISTS trg_vouchers_posted_frozen "
        "BEFORE UPDATE ON vouchers FOR EACH ROW "
        "WHEN OLD.state = 'posted' AND ("
        "NEW.kind IS NOT OLD.kind OR "
        "NEW.number IS NOT OLD.number OR "
        "COALESCE(NEW.party_id,-1) IS NOT COALESCE(OLD.party_id,-1) OR "
        "COALESCE(NEW.direct_account_id,-1) IS NOT "
        "COALESCE(OLD.direct_account_id,-1) OR "
        "NEW.cash_box_id IS NOT OLD.cash_box_id OR "
        "NEW.voucher_date IS NOT OLD.voucher_date OR "
        "NEW.currency_id IS NOT OLD.currency_id OR "
        "NEW.fx_rate IS NOT OLD.fx_rate OR "
        "NEW.amount_doc_minor IS NOT OLD.amount_doc_minor OR "
        "NEW.amount_base_minor IS NOT OLD.amount_base_minor OR "
        "COALESCE(NEW.move_id,-1) IS NOT COALESCE(OLD.move_id,-1)) "
        "BEGIN "
        "SELECT RAISE(ABORT, 'السند المرحّل لا تعدل — التصحيح بمطابقة "
        "تكميلية أو مستند معاكس (DQ-0303)'); END",
    "CREATE TRIGGER IF NOT EXISTS trg_vouchers_no_delete_posted "
        "BEFORE DELETE ON vouchers FOR EACH ROW "
        "WHEN OLD.state <> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'السند المرحّل لا يحذف (DQ-0304)'); END",
    // صفوف مطابقة السند المرحّل مجمدة — والمسودة تُعدَّل بحرية قبل الترحيل
    "CREATE TRIGGER IF NOT EXISTS trg_voucher_allocations_frozen_insert "
        "BEFORE INSERT ON voucher_allocations FOR EACH ROW "
        "WHEN (SELECT state FROM vouchers WHERE id = NEW.voucher_id) "
        "<> 'draft' "
        "BEGIN "
        "SELECT RAISE(ABORT, 'مطابقات السند المرحّل لا تضاف — التصحيح "
        "بمطابقة تكميلية (DQ-0305)'); END",
    "CREATE TRIGGER IF NOT EXISTS trg_voucher_allocations_frozen_update "
        "BEFORE UPDATE ON voucher_allocations FOR EACH ROW "
        "WHEN (SELECT state FROM vouchers WHERE id = OLD.voucher_id) "
        "= 'posted' "
        "BEGIN SELECT RAISE(ABORT, 'مطابقات السند المرحّل لا تعدل (DQ-0306)'); END",
    "CREATE TRIGGER IF NOT EXISTS trg_voucher_allocations_frozen_delete "
        "BEFORE DELETE ON voucher_allocations FOR EACH ROW "
        "WHEN (SELECT state FROM vouchers WHERE id = OLD.voucher_id) "
        "= 'posted' "
        "BEGIN SELECT RAISE(ABORT, 'مطابقات السند المرحّل لا تحذف (DQ-0307)'); END",
    // حاجز ثالث: لا مطابقة على فاتورة مسودة حتى لو تسللت بمعاملة خارجية
    "CREATE TRIGGER IF NOT EXISTS trg_voucher_allocations_no_draft_invoice "
        "BEFORE INSERT ON voucher_allocations FOR EACH ROW "
        "WHEN (SELECT state FROM invoices WHERE id = NEW.invoice_id) "
        "= 'draft' "
        "BEGIN "
        "SELECT RAISE(ABORT, 'لا مطابقة على فاتورة مسودة — تُرحَّل أولاً (DQ-0308)'); "
        "END",
    // تجميد التحويل المرحّل — قيد الطرفين لحظي لا مساس به (F-068)
    "CREATE TRIGGER IF NOT EXISTS trg_box_transfers_posted_frozen "
        "BEFORE UPDATE ON box_transfers FOR EACH ROW "
        "WHEN OLD.state = 'posted' AND ("
        "NEW.number IS NOT OLD.number OR "
        "NEW.from_box_id IS NOT OLD.from_box_id OR "
        "NEW.to_box_id IS NOT OLD.to_box_id OR "
        "NEW.transfer_date IS NOT OLD.transfer_date OR "
        "NEW.currency_id IS NOT OLD.currency_id OR "
        "NEW.fx_rate IS NOT OLD.fx_rate OR "
        "NEW.amount_doc_minor IS NOT OLD.amount_doc_minor OR "
        "NEW.amount_base_minor IS NOT OLD.amount_base_minor OR "
        "COALESCE(NEW.move_id,-1) IS NOT COALESCE(OLD.move_id,-1)) "
        "BEGIN "
        "SELECT RAISE(ABORT, 'التحويل المرحّل لا تعدل (DQ-0309)'); END",
    "CREATE TRIGGER IF NOT EXISTS trg_box_transfers_no_delete_posted "
        "BEFORE DELETE ON box_transfers FOR EACH ROW "
        "WHEN OLD.state <> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'التحويل المرحّل لا يحذف (DQ-0310)'); END",
    // تجميد التسوية المرحّلة — مستند موثق مرقّم لا يعدل (س-17)
    "CREATE TRIGGER IF NOT EXISTS trg_cash_adjustments_posted_frozen "
        "BEFORE UPDATE ON cash_adjustments FOR EACH ROW "
        "WHEN OLD.state = 'posted' AND ("
        "NEW.number IS NOT OLD.number OR "
        "NEW.cash_box_id IS NOT OLD.cash_box_id OR "
        "NEW.adjustment_date IS NOT OLD.adjustment_date OR "
        "NEW.direction IS NOT OLD.direction OR "
        "NEW.currency_id IS NOT OLD.currency_id OR "
        "NEW.fx_rate IS NOT OLD.fx_rate OR "
        "NEW.amount_doc_minor IS NOT OLD.amount_doc_minor OR "
        "NEW.amount_base_minor IS NOT OLD.amount_base_minor OR "
        "NEW.reason IS NOT OLD.reason OR "
        "COALESCE(NEW.move_id,-1) IS NOT COALESCE(OLD.move_id,-1)) "
        "BEGIN "
        "SELECT RAISE(ABORT, 'التسوية المرحّلة لا تعدل (DQ-0311)'); END",
    "CREATE TRIGGER IF NOT EXISTS trg_cash_adjustments_no_delete_posted "
        "BEFORE DELETE ON cash_adjustments FOR EACH ROW "
        "WHEN OLD.state <> 'draft' "
        "BEGIN SELECT RAISE(ABORT, 'التسوية المرحّلة لا تحذف (DQ-0312)'); END",
  ];
  for (final sql in triggers) {
    await db.customStatement(sql);
  }
}

Future<void> createClosingTriggers(DatabaseConnectionUser db) async {
  // ═══ حواجز الإقفال الثالثة (دفعة 6 — ترحيلة v9): المجال يفحص فترة
  // التاريخ (MoveClosedPeriod وأخواتها الأربع) والمحرك يمنع قبل أي كتابة
  // والقاعدة تحبط أي إدراج أو ترحيل خام في فترة مقفلة — الحاجز الثالث
  // على نمط D-067 (07 §2.2). DROP+CREATE فإعادة التعريف موثقة آمنة
  // التكرار (نمط توسعة حاجز سالب الصندوق س33). والمستندات القيدية
  // الستة بأعمدة تواريخها (الجلسة سادستها منذ الدفعة 25 — س-19/D-186)،
  // والفواتير بحالتَيها المحسومتين posted/paid
  // (النقدية غير المردودة «paid» فوراً — دفعة 4).
  //
  // س97 — حسم علة الجهاز الموثقة (D-197 بلوق المالك الأول الحرفي
  // «no such table: main.stock_receipts» عند CREATE TRIGGER
  // trg_stock_receipts_closed_period_insert): بذر الجداول قبل الحواجز
  // كان موضعاً في الخطوات (v9/v16) لا في الدالة ذاتها — فمسار يبدأ
  // من v14 مثلاً لا يعيد v9، وخطوة v16 أعادت الحواجز قبل أن تولد
  // جداول الإذنين (v17) فانفجر الافتتاح بدورة أبدية على جهاز المالك.
  // العلاج الجذري: الدالة تؤمّن جداول حواجزها بنفسها قبل أي حاجز —
  // ثلاثة بوانٍ IF NOT EXISTS آمنة التكرار أي مسار وصول وكل بقايا
  // استدعاء خارجي تصير لا-عملية — فقاعدة «حاجز المستند القيدي لا
  // يسبق جدوله» صارت مضمونة ببنية الدالة لا بترتيب مواضع الاستدعاء
  // (درس س79 معمَّم). وجداول مجال المحرك (moves/invoices/vouchers/
  // cash_adjustments) من مخطط التهيئة القديم فقائمة على كل مسار.
  // وكل جدول يُضاف مستقبلاً إلى docTables يجب أن يبذر بانيته هنا
  // قبل الحاجز — لا في خطوة الترحيلة — إلزاماً.
  await createTransferTables(db);
  await createCountTables(db);
  await createMovementDocTables(db);
  const docTables = <(String, String, String)>[
    ('moves', 'date_text', "'posted'"),
    ('invoices', 'invoice_date', "'posted', 'paid'"),
    ('vouchers', 'voucher_date', "'posted'"),
    ('box_transfers', 'transfer_date', "'posted'"),
    ('cash_adjustments', 'adjustment_date', "'posted'"),
    // الدفعة 25 (س-19/D-186): جلسة الجرد تُرحّل قيداً محاسبياً فتاريخها
    // تحكمه الفترة خلافاً للتحويل بلا قيد — الإدراج المرحّل مباشرة
    // والانتقال جارٍ→مرحّل كلاهما محجوبان بفترة مقفلة.
    ('stock_counts', 'count_date', "'posted'"),
    // الدفعة 26 (F-209/F-210 س85/D-189): الإذنان سابع وثامن المستندات
    // القيدية — يُنشآن مرحّلين مباشرة (بلا مسودة) فالحاجز على الإدراج
    // وحده، والانتقال state→posted محجوب احتياطاً كالجلسة.
    ('stock_receipts', 'receipt_date', "'posted'"),
    ('stock_issues', 'issue_date', "'posted'"),
  ];
  for (final (table, dateColumn, committedStates) in docTables) {
    final periodClosed = '(SELECT p.state FROM periods p '
        'WHERE p.is_deleted = 0 '
        'AND p.start_date_text <= NEW.$dateColumn '
        'AND p.end_date_text >= NEW.$dateColumn LIMIT 1) = '
        "'closed'";
    // الدفعة 32 (تاسعة م2/س-21/F-077): قيود الإقفال السنوي الثلاثة
    // مرحّلة بتاريخ ذي الحجة داخل فترتها المقفلة لأنها جزء من عملية
    // الإقفال ذاتها — فالإعفاء على جدول moves حصراً وبمرجع
    // ref_doc_type = 'fiscal_year' حصراً، وهو ما يكتبه محرك الإقفال
    // وحده (وحاجز المحرك bypassClosedPeriod مضبوط على المسار ذاته —
    // قفلٌ مزدوج: لا مسار آخر يكتب المرجع ولا يمرر الاستثناء).
    final exemption = table == 'moves'
        ? " AND COALESCE(NEW.ref_doc_type,'') <> 'fiscal_year'"
        : '';
    await db.customStatement(
        'DROP TRIGGER IF EXISTS trg_${table}_closed_period_insert');
    await db.customStatement(
        'DROP TRIGGER IF EXISTS trg_${table}_closed_period_post');
    await db.customStatement(
      'CREATE TRIGGER trg_${table}_closed_period_insert '
      'BEFORE INSERT ON $table FOR EACH ROW '
      "WHEN NEW.state IN ($committedStates) AND $periodClosed$exemption "
      "BEGIN SELECT RAISE(ABORT, 'فترة مقفلة: لا ترحيل فيها "
      "(حاجز القاعدة) (DQ-0601)'); END",
    );
    await db.customStatement(
      'CREATE TRIGGER trg_${table}_closed_period_post '
      'BEFORE UPDATE OF state ON $table FOR EACH ROW '
      "WHEN NEW.state IN ($committedStates) "
      'AND OLD.state NOT IN ($committedStates) AND $periodClosed$exemption '
      "BEGIN SELECT RAISE(ABORT, 'فترة مقفلة: لا ترحيل فيها "
      "(حاجز القاعدة) (DQ-0601)'); END",
    );
  }
}
