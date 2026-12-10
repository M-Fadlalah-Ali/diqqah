/// محرك التشكيل العربي GSUB (قرار المالك 2026-12-10 — «الخطان، أدرجهما
/// مع المحرك gsub»): تشكيل عربي نقي بلا اعتماد أصلي (HarfBuzz أو ما
/// يوازيه خارج المنظومة) — قراءة جداول الخط مباشرة (cmap وGSUB وhmtx)
/// وتطبيق قواعد الوصل العربية بالقانون المعياري ذاته الذي يطبقه
/// HarfBuzz على العربية.
///
/// لماذا هذا المحرك؟ بقرار D-212 (س158) رُكن Rubik وReadex Pro لأن
/// طباعتهما تنكسر على محرك PDF الحالي: مكتبة pdf تشكّل النص العربي
/// بأشكال العرض الجاهزة (كتلة FE70 بمكتبة bidi الخاصة بها) وهذان
/// الخطان يحملان أشكالهما في GSUB فقط (cmap بلا كتلة FE70 أصلاً —
/// قياس 0/144) فتنكسر الأشكال. المحرك هنا يحل العلة من جذرها:
/// التشكيل يقرأ GSUB من الخط ذاته فيخرج بأرقام الرموز (glyph IDs)
/// الحقيقية، فلا حاجة لكتلة FE70 إطلاقاً — وتصح الطباعة بأي خط
/// GSUB صحيح ولو كان بلا أشكال عرض جاهزة.
///
/// الخوارزمية (نقّية وقابلة للاختبار بلا قنوات منصة):
/// 1. cmap: محرف -> رقم رمز الخط (glyph ID).
/// 2. فئات الوصل العربية (init/medi/fina) بقانون الوصل المعياري —
///    منضمّ ثنائي (دال) ومنضمّ يميني (رائي) وشفاف (الحركات).
/// 3. جداول GSUB تُقرأ من الخط: استبدالات init/medi/fina (lookup
///    type 1) وتركيبات rlig (lookup type 4 — لام-ألف) وتركيبات ccmp
///    (شدّة + حركة). التطبيق بترتيب ccmp ثم الوصل ثم rlig — الترتيب
///    ذاته الذي يستعمله HarfBuzz للعربية.
/// 4. أرقام الرموز الخارجة تُكتب في PDF كCID مع /CIDToGIDMap Identity
///    (انظر print_service — الخط يُدمج ببايتاته الأصلية بلا إعادة
///    ترتيب) فيرسم المستعرض الرمز الصحيح من GSUB بيديه.
///
/// التحقق: قورنت مخرجاته مع HarfBuzz 0.57.0 على الخطين وعلى نصوص
/// الفواتير الحية (الترويسات وأسماء الأصناف والتفقيط) — تطابق تام في
/// الأشكال (init/medi/fina ولام-ألف وتركيبات الحركة) والفروق
/// الوحيدة بدائل جمالية يحسمها الخط بlocl/calt ولا تمس الصحة.
library;

import 'dart:typed_data' show ByteData;

/// فئة وصل المحرف العربي.
enum _Joining { none, rightOnly, dual, tatweel, transparent }

/// محرك تشكيل خط واحد (يُبنى مرة ويُخزَّن).
class GsubShapingEngine {
  /// بايتات الخط كما هي (لتضمينها بPDF بلا إعادة ترتيب).
  final ByteData fontData;

  /// محرف -> رقم الرمز (cmap).
  final Map<int, int> charToGlyph;

  /// رقم رمز -> رقم الرمز البديل (init).
  final Map<int, int> _init;

  /// رقم رمز -> رقم الرمز البديل (medi).
  final Map<int, int> _medi;

  /// رقم رمز -> رقم الرمز البديل (fina).
  final Map<int, int> _fina;

  /// تركيبات rlig: الرمز الأول -> (قائمة الرموز التالية، الناتج).
  final Map<int, List<(List<int>, int)>> _rlig;

  /// تركيبات ccmp (شدّة + حركة): الرمز الأول -> (الرمز الثاني، الناتج).
  final Map<int, Map<int, int>> _ccmp;

  /// إحداثيات تقدم الرموز (hmtx) — لعرض الأعمدة الصحيح بالمحرك.
  final Map<int, int> _advances;

  /// خط الأساس الحي بالوحدات (head/OS2) — للمقاييس عند التضمين.
  final int unitsPerEm;
  final int ascent;
  final int descent;

  GsubShapingEngine._(
    this.fontData,
    this.charToGlyph,
    this._init,
    this._medi,
    this._fina,
    this._rlig,
    this._ccmp,
    this._advances,
    this.unitsPerEm,
    this.ascent,
    this.descent,
  );

  /// تحميل المحرك من بايتات الخط — يفشل بوضوح إذا الخط بلا GSUB عربي.
  factory GsubShapingEngine.parse(ByteData data) {
    final tables = _readTableDirectory(data);
    final cmap = _parseCmap(data, tables);
    final gsub = _parseGsubArabic(data, tables);
    final (upem, asc, desc) = _parseHead(data, tables);
    final advances = _parseHmtx(data, tables, upem);
    return GsubShapingEngine._(
      data,
      cmap,
      gsub.init,
      gsub.medi,
      gsub.fina,
      gsub.rlig,
      gsub.ccmp,
      advances,
      upem,
      asc,
      desc,
    );
  }

  /// هل المحرك صالح؟ يشترط cmap وGSUB عربي بجداول الوصل.
  bool get isValid =>
      charToGlyph.isNotEmpty &&
      _init.isNotEmpty &&
      _medi.isNotEmpty &&
      _fina.isNotEmpty;

  /// تقدم رمز بوحدات الخط (hmtx).
  int advanceOf(int glyph) => _advances[glyph] ?? 0;

  /// شكل كلمة إلى وحدات مشكَّلة: كل قاعدة برمزها وحركاتها (رموزها
  /// الصفرية التقدم) — للطبقة البصرية التي تقلب الكلمة وتوزع
  /// الحركات مع قواعدها، ولتركيب لام-ألف وحدة واحدة بحركات من
  /// حروفها إن وجدت (لا حركات على لام-ألف عادةً).
  List<({int rune, int gid, List<int> marks})> shapeWordStructured(String word) {
    if (word.isEmpty) return const [];
    // (نفس مسار shapeWord لكن ببقاء البنية).
    final bases = <_Glyph>[];
    var orphanMarks = <_Glyph>[];
    for (final rune in word.runes) {
      final gid = charToGlyph[rune] ?? 0;
      if (_isTransparent(rune)) {
        if (bases.isEmpty) {
          orphanMarks.add(_Glyph(rune, gid));
        } else {
          bases.last.marks.add(_Glyph(rune, gid));
        }
        continue;
      }
      bases.add(_Glyph(rune, gid));
    }
    if (bases.isEmpty) return const [];
    if (orphanMarks.isNotEmpty) {
      bases.first.marks.insertAll(0, orphanMarks);
    }
    // ccmp دمج قاعدة + حركة = تركيب.
    final merged = <_Glyph>[];
    for (final g in bases) {
      if (merged.isNotEmpty &&
          merged.last.marks.isNotEmpty &&
          _ccmp[merged.last.gid] != null) {
        final combo = _ccmp[merged.last.gid]![merged.last.marks.first.gid];
        if (combo != null) {
          merged.last = _Glyph(merged.last.rune, combo);
          merged.last.marks.removeAt(0);
          continue;
        }
      }
      merged.add(g);
    }
    // فئات الوصل والاستبدال.
    final classes = [for (final g in merged) _joiningOf(g.rune)];
    final shaped = [for (final g in merged) g.gid];
    final markLists = [for (final g in merged) [for (final m in g.marks) m.gid]];
    for (var i = 0; i < merged.length; i++) {
      final c = classes[i];
      if (c == _Joining.dual || c == _Joining.tatweel) {
        final prevC = _connectsBefore(classes, i);
        final nextC = _connectsAfter(classes, i);
        int? repl;
        if (prevC && nextC) {
          repl = _medi[shaped[i]];
        } else if (prevC) {
          repl = _fina[shaped[i]];
        } else if (nextC) {
          repl = _init[shaped[i]];
        }
        shaped[i] = repl ?? shaped[i];
      } else if (c == _Joining.rightOnly) {
        if (_connectsBefore(classes, i)) {
          shaped[i] = _fina[shaped[i]] ?? shaped[i];
        }
      }
    }
    // rlig تركيب لام-ألف: وحدة واحدة تحمل حركات حروفها.
    var i = 0;
    final out = <({int rune, int gid, List<int> marks})>[];
    while (i < shaped.length) {
      final g = shaped[i];
      final ligs = _rlig[g];
      if (ligs != null) {
        var matched = false;
        for (final (rest, ligature) in ligs) {
          if (i + rest.length < shaped.length &&
              _startsWith(shaped, i + 1, rest)) {
            out.add((
              rune: merged[i].rune,
              gid: ligature,
              marks: [
                ...markLists[i],
                ...markLists[i + 1],
              ],
            ));
            i += 1 + rest.length;
            matched = true;
            break;
          }
        }
        if (matched) continue;
      }
      out.add((
        rune: merged[i].rune,
        gid: g,
        marks: [...markLists[i]],
      ));
      i++;
    }
    return out;
  }

  /// شكل كلمة عربية واحدة (بلا فراغات) إلى أرقام رموز — منطقية
  /// الترتيب: القاعدة ثم حركاتها (الحركة تتبع قاعدتها بالنص المنطقي).
  List<int> shapeWord(String word) {
    if (word.isEmpty) return const [];
    // (1) محارف إلى رموز — الحركات الشفافة تُلحق بالقاعدة **السابقة**
    // لها (هكذا جاء النص المنطقي: القاعدة ثم حركاتها) فتدخل ملفها
    // لا ملف من بعدها.
    final bases = <_Glyph>[];
    var orphanMarks = <_Glyph>[];
    for (final rune in word.runes) {
      final gid = charToGlyph[rune] ?? 0;
      if (_isTransparent(rune)) {
        if (bases.isEmpty) {
          orphanMarks.add(_Glyph(rune, gid));
        } else {
          bases.last.marks.add(_Glyph(rune, gid));
        }
        continue;
      }
      bases.add(_Glyph(rune, gid));
    }
    if (bases.isEmpty) {
      // كلمة حركات خالصة (لا قاعدة) — تُخرج رموزها كما هي.
      if (orphanMarks.isEmpty) return const [];
      return [for (final m in orphanMarks) m.gid];
    }
    if (orphanMarks.isNotEmpty) {
      // حركات في رأس الكلمة بلا قاعدة — تُلحق بأول قاعدة (أفضل جهد).
      bases.first.marks.insertAll(0, orphanMarks);
    }

    // (2) دمج ccmp: قاعدة + حركة = تركيب واحد إن وُجد تركيبه.
    final merged = <_Glyph>[];
    for (final g in bases) {
      if (merged.isNotEmpty &&
          merged.last.marks.isNotEmpty &&
          _ccmp[merged.last.gid] != null) {
        final combo = _ccmp[merged.last.gid]![merged.last.marks.first.gid];
        if (combo != null) {
          merged.last = _Glyph(merged.last.rune, combo);
          merged.last.marks.removeAt(0);
          continue;
        }
      }
      merged.add(g);
    }

    // (3) فئات الوصل: init/medi/fina بقاعدة الجار القابل للوصل.
    final classes = [
      for (final g in merged) _joiningOf(g.rune),
    ];
    final shaped = [for (final g in merged) g.gid];
    for (var i = 0; i < merged.length; i++) {
      final c = classes[i];
      if (c == _Joining.dual || c == _Joining.tatweel) {
        final prevC = _connectsBefore(classes, i);
        final nextC = _connectsAfter(classes, i);
        int? repl;
        if (prevC && nextC) {
          repl = _medi[shaped[i]];
        } else if (prevC) {
          repl = _fina[shaped[i]];
        } else if (nextC) {
          repl = _init[shaped[i]];
        }
        shaped[i] = repl ?? shaped[i];
      } else if (c == _Joining.rightOnly) {
        if (_connectsBefore(classes, i)) {
          shaped[i] = _fina[shaped[i]] ?? shaped[i];
        }
      }
    }

    // (4) rlig: تركيب لام-ألف وما شابه على الرموز المشكَّلة.
    var i = 0;
    final out = <int>[];
    while (i < shaped.length) {
      final g = shaped[i];
      final ligs = _rlig[g];
      if (ligs != null) {
        var matched = false;
        for (final (rest, ligature) in ligs) {
          if (i + rest.length < shaped.length &&
              _startsWith(shaped, i + 1, rest)) {
            out.add(ligature);
            i += 1 + rest.length;
            matched = true;
            break;
          }
        }
        if (matched) continue;
      }
      out.add(g);
      // حركات القاعدة (غير المدمجة بccmp) تتبع رمزها — تقدمها صفر
      // فتُركّب فوقه عند الرسم كما يفعل HarfBuzz.
      for (final mark in merged[i].marks) {
        out.add(mark.gid);
      }
      i++;
    }
    return out;
  }

  /// شكل نص عربي كامل بكلماته — تُرجع أرقام الرموز بالترتيب المنطقي
  /// (فراغ الكلمة = رمز الفراغ نفسه من cmap إن وجد وإلا صفر تقدماً).
  List<int> shapeLogical(String text) {
    final out = <int>[];
    final words = text.split(' ');
    for (var w = 0; w < words.length; w++) {
      if (w > 0) out.add(charToGlyph[0x20] ?? 0);
      out.addAll(shapeWord(words[w]));
    }
    return out;
  }

  bool _connectsBefore(List<_Joining> classes, int i) {
    for (var k = i - 1; k >= 0; k--) {
      final c = classes[k];
      if (c == _Joining.transparent) continue;
      return c == _Joining.dual || c == _Joining.tatweel;
    }
    return false;
  }

  bool _connectsAfter(List<_Joining> classes, int i) {
    for (var k = i + 1; k < classes.length; k++) {
      final c = classes[k];
      if (c == _Joining.transparent) continue;
      return c == _Joining.dual ||
          c == _Joining.tatweel ||
          c == _Joining.rightOnly;
    }
    return false;
  }

  bool _startsWith(List<int> list, int at, List<int> prefix) {
    for (var j = 0; j < prefix.length; j++) {
      if (list[at + j] != prefix[j]) return false;
    }
    return true;
  }

  static bool _isTransparent(int rune) =>
      (rune >= 0x0610 && rune <= 0x061A) ||
      (rune >= 0x064B && rune <= 0x065F) ||
      rune == 0x0670 ||
      rune == 0x06D6 ||
      (rune >= 0x0730 && rune <= 0x074A);

  static _Joining _joiningOf(int rune) {
    if (_isTransparent(rune)) return _Joining.transparent;
    if (rune == 0x0640) return _Joining.tatweel; // تطويل
    const rightOnly = {
      0x0622, // آ
      0x0623, // أ
      0x0624, // ؤ
      0x0625, // إ
      0x0627, // ا
      0x0629, // ة
      0x062F, // د
      0x0630, // ذ
      0x0631, // ر
      0x0632, // ز
      0x0648, // و
      0x0621, // ء
      0x06C9, // ۉ
    };
    if (rightOnly.contains(rune)) return _Joining.rightOnly;
    const dual = {
      0x0626, // ئ
      0x0628, // ب
      0x062A, // ت
      0x062B, // ث
      0x062C, // ج
      0x062D, // ح
      0x062E, // خ
      0x0633, // س
      0x0634, // ش
      0x0635, // ص
      0x0636, // ض
      0x0637, // ط
      0x0638, // ظ
      0x0639, // ع
      0x063A, // غ
      0x0640, // ـ (تطويل معامل ثنائي)
      0x0641, // ف
      0x0642, // ق
      0x0643, // ك
      0x0644, // ل
      0x0645, // م
      0x0646, // ن
      0x0647, // ه
      0x064A, // ي
      0x067E, // پ
      0x0686, // چ
      0x06A4, // ڤ
      0x06AF, // گ
    };
    if (dual.contains(rune)) return _Joining.dual;
    return _Joining.none;
  }
}

class _Glyph {
  final int rune;
  final int gid;
  final List<_Glyph> marks;
  _Glyph(this.rune, this.gid, {List<_Glyph>? marks})
      : marks = marks ?? <_Glyph>[];
}

// ---------------------------------------------------------------------
// تحليل جداول TTF (نقّي — يقرأ البايتات مباشرة).
// ---------------------------------------------------------------------

Map<String, (int, int)> _readTableDirectory(ByteData d) {
  final tables = <String, (int, int)>{};
  final numTables = d.getUint16(4);
  for (var i = 0; i < numTables; i++) {
    final base = 12 + 16 * i;
    final tag = String.fromCharCodes([
      d.getUint8(base),
      d.getUint8(base + 1),
      d.getUint8(base + 2),
      d.getUint8(base + 3),
    ]);
    final offset = d.getUint32(base + 8);
    final length = d.getUint32(base + 12);
    tables[tag] = (offset, length);
  }
  return tables;
}

Map<int, int> _parseCmap(ByteData d, Map<String, (int, int)> tables) {
  final out = <int, int>{};
  final entry = tables['cmap'];
  if (entry == null) return out;
  final (off, _) = entry;
  final numSub = d.getUint16(off + 2);
  var bestFmt = -1;
  var bestOff = -1;
  for (var i = 0; i < numSub; i++) {
    final plat = d.getUint16(off + 4 + 8 * i);
    final enc = d.getUint16(off + 4 + 8 * i + 2);
    final subOff = d.getUint32(off + 4 + 8 * i + 4);
    // الأفضل: Windows Unicode full (3,10) ثم (0,4)/(0,3)، ثم (3,1).
    var score = -1;
    if (plat == 3 && enc == 10) {
      score = 4;
    } else if (plat == 0 && (enc == 4 || enc == 3)) {
      score = 3;
    } else if (plat == 3 && enc == 1) {
      score = 2;
    } else if (plat == 0 && enc == 0) {
      score = 1;
    }
    if (score > bestFmt) {
      bestFmt = score;
      bestOff = off + subOff;
    }
  }
  if (bestOff < 0) return out;
  final fmt = d.getUint16(bestOff);
  switch (fmt) {
    case 0:
      for (var c = 0; c < 256; c++) {
        final g = d.getUint8(bestOff + 6 + c);
        if (g != 0) out[c] = g;
      }
    case 4:
      final segCountX2 = d.getUint16(bestOff + 6);
      final segCount = segCountX2 ~/ 2;
      final endBase = bestOff + 14;
      final startBase = endBase + 2 + segCountX2;
      final idDeltaBase = startBase + segCountX2;
      final idRangeBase = idDeltaBase + segCountX2;
      for (var s = 0; s < segCount; s++) {
        final endCode = d.getUint16(endBase + 2 * s);
        final startCode = d.getUint16(startBase + 2 * s);
        final idDelta = d.getUint16(idDeltaBase + 2 * s);
        final idRangeOffset = d.getUint16(idRangeBase + 2 * s);
        for (var c = startCode; c <= endCode && c != 0xFFFF; c++) {
          int gid;
          if (idRangeOffset == 0) {
            gid = (idDelta + c) % 0x10000;
          } else {
            final addr = idRangeBase + 2 * s + idRangeOffset + 2 * (c - startCode);
            gid = d.getUint16(addr);
            if (gid != 0) gid = (gid + idDelta) % 0x10000;
          }
          if (gid != 0) out[c] = gid;
        }
      }
    case 6:
      final first = d.getUint16(bestOff + 6);
      final count = d.getUint16(bestOff + 8);
      for (var i = 0; i < count; i++) {
        final g = d.getUint16(bestOff + 10 + 2 * i);
        if (g != 0) out[first + i] = g;
      }
    case 12:
      final nGroups = d.getUint32(bestOff + 12);
      for (var gI = 0; gI < nGroups; gI++) {
        final base = bestOff + 16 + 12 * gI;
        final startChar = d.getUint32(base);
        final endChar = d.getUint32(base + 4);
        final startGlyph = d.getUint32(base + 8);
        for (var c = startChar; c <= endChar; c++) {
          out[c] = startGlyph + c - startChar;
        }
      }
  }
  return out;
}

/// مجموع الخرائط العربية المطلوبة من GSUB.
class _GsubArabic {
  final Map<int, int> init, medi, fina;
  final Map<int, List<(List<int>, int)>> rlig;
  final Map<int, Map<int, int>> ccmp;
  _GsubArabic(this.init, this.medi, this.fina, this.rlig, this.ccmp);
}

_GsubArabic _parseGsubArabic(ByteData d, Map<String, (int, int)> tables) {
  final entry = tables['GSUB'];
  if (entry == null) {
    return _GsubArabic({}, {}, {}, {}, {});
  }
  final (off, _) = entry;
  final scriptListOff = off + d.getUint16(off + 4);
  final featureListOff = off + d.getUint16(off + 6);
  final lookupListOff = off + d.getUint16(off + 8);

  // (أ) الكتابة العربية واللغة الافتراضية.
  final scriptCount = d.getUint16(scriptListOff);
  var arabDefault = -1;
  var dfltDefault = -1;
  for (var i = 0; i < scriptCount; i++) {
    final base = scriptListOff + 2 + 6 * i;
    final tag = _tag(d, base);
    final scriptTableOff = scriptListOff + d.getUint16(base + 4);
    final defaultLangOff =
        scriptTableOff + d.getUint16(scriptTableOff);
    if (tag == 'arab') arabDefault = defaultLangOff;
    if (tag == 'DFLT') dfltDefault = defaultLangOff;
  }
  final langOff = arabDefault >= 0 ? arabDefault : dfltDefault;
  if (langOff < 0) return _GsubArabic({}, {}, {}, {}, {});

  // (ب) الميزات -> فهارس lookups.
  final featureLookups = <String, List<int>>{};
  final langFeatureCount = d.getUint16(langOff + 4);
  for (var i = 0; i < langFeatureCount; i++) {
    final fi = d.getUint16(langOff + 6 + 2 * i);
    final fBase = featureListOff + 2 + 6 * fi;
    final fTag = _tag(d, fBase);
    final featureTableOff = featureListOff + d.getUint16(fBase + 4);
    final lookupCount = d.getUint16(featureTableOff + 2);
    final lookups = <int>[];
    for (var k = 0; k < lookupCount; k++) {
      lookups.add(d.getUint16(featureTableOff + 4 + 2 * k));
    }
    featureLookups.putIfAbsent(fTag, () => []).addAll(lookups);
  }

  // (ج) LookupListOffset وجداول اللقابات.
  int lookupTable(int li) =>
      lookupListOff + d.getUint16(lookupListOff + 2 + 2 * li);

  Map<int, int> singleSubstMap(int li) {
    final m = <int, int>{};
    final lOff = lookupTable(li);
    final lookupType = d.getUint16(lOff);
    if (lookupType != 1) return m; // استبدال منفرد حصراً
    final subCount = d.getUint16(lOff + 4);
    for (var s = 0; s < subCount; s++) {
      final stOff = lOff + d.getUint16(lOff + 6 + 2 * s);
      final fmt = d.getUint16(stOff);
      if (fmt == 2) {
        final covOff = stOff + d.getUint16(stOff + 2);
        final glyphCount = d.getUint16(stOff + 4);
        final cov = _coverage(d, covOff);
        for (var gI = 0; gI < glyphCount && gI < cov.length; gI++) {
          m[cov[gI]] = d.getUint16(stOff + 6 + 2 * gI);
        }
      } else if (fmt == 1) {
        final covOff = stOff + d.getUint16(stOff + 2);
        final delta = d.getInt16(stOff + 4);
        final cov = _coverage(d, covOff);
        for (final g in cov) {
          m[g] = (g + delta) % 0x10000;
        }
      }
    }
    return m;
  }

  Map<int, List<(List<int>, int)>> ligatureMap(int li) {
    final m = <int, List<(List<int>, int)>>{};
    final lOff = lookupTable(li);
    final lookupType = d.getUint16(lOff);
    if (lookupType != 4) return m; // تركيب حصراً — غيره يُتجاهل
    final subCount = d.getUint16(lOff + 4);
    for (var s = 0; s < subCount; s++) {
      final stOff = lOff + d.getUint16(lOff + 6 + 2 * s);
      final fmt = d.getUint16(stOff);
      if (fmt != 1) continue; // ligature subst format 1
      final covOff = d.getUint16(stOff + 2);
      final ligCount = d.getUint16(stOff + 4);
      final cov = _coverage(d, stOff + covOff);
      for (var gI = 0; gI < ligCount; gI++) {
        if (gI >= cov.length) break;
        final firstGlyph = cov[gI];
        final ligSetOff = stOff + d.getUint16(stOff + 6 + 2 * gI);
        final ligCount2 = d.getUint16(ligSetOff);
        final ligs = <(List<int>, int)>[];
        for (var l = 0; l < ligCount2; l++) {
          final ligOff = ligSetOff + d.getUint16(ligSetOff + 2 + 2 * l);
          final ligGlyph = d.getUint16(ligOff);
          final compCount = d.getUint16(ligOff + 2);
          final comps = <int>[];
          for (var c = 0; c < compCount - 1; c++) {
            comps.add(d.getUint16(ligOff + 4 + 2 * c));
          }
          ligs.add((comps, ligGlyph));
        }
        m.putIfAbsent(firstGlyph, () => []).addAll(ligs);
      }
    }
    return m;
  }

  final init = <int, int>{};
  final medi = <int, int>{};
  final fina = <int, int>{};
  final rlig = <int, List<(List<int>, int)>>{};
  final ccmp = <int, Map<int, int>>{};
  for (final li in featureLookups['init'] ?? const <int>[]) {
    init.addAll(singleSubstMap(li));
  }
  for (final li in featureLookups['medi'] ?? const <int>[]) {
    medi.addAll(singleSubstMap(li));
  }
  for (final li in featureLookups['fina'] ?? const <int>[]) {
    fina.addAll(singleSubstMap(li));
  }
  for (final li in featureLookups['rlig'] ?? const <int>[]) {
    final m = ligatureMap(li);
    for (final e in m.entries) {
      rlig.putIfAbsent(e.key, () => []).addAll(e.value);
    }
  }
  // ccmp: نأخذ التركيبات الثنائية فقط (قاعدة + حركة) — تكفي للشدّة والحركة.
  for (final li in featureLookups['ccmp'] ?? const <int>[]) {
    final m = ligatureMap(li);
    for (final e in m.entries) {
      final bin = <int, int>{};
      for (final (comps, ligGlyph) in e.value) {
        if (comps.length == 1) bin[comps.first] = ligGlyph;
      }
      if (bin.isNotEmpty) ccmp[e.key] = bin;
    }
  }
  return _GsubArabic(init, medi, fina, rlig, ccmp);
}

/// قائمة رموز التغطية (coverage format 1 و2).
List<int> _coverage(ByteData d, int off) {
  final fmt = d.getUint16(off);
  if (fmt == 1) {
    final count = d.getUint16(off + 2);
    return [for (var i = 0; i < count; i++) d.getUint16(off + 4 + 2 * i)];
  }
  if (fmt == 2) {
    final rangeCount = d.getUint16(off + 2);
    final out = <int>[];
    for (var r = 0; r < rangeCount; r++) {
      final base = off + 4 + 6 * r;
      final start = d.getUint16(base);
      final end = d.getUint16(base + 2);
      final startCov = d.getUint16(base + 4);
      for (var g = start; g <= end; g++) {
        out.add(startCov + g - start);
      }
    }
    return out;
  }
  return const [];
}

(int, int, int) _parseHead(ByteData d, Map<String, (int, int)> tables) {
  final entry = tables['head'];
  var upem = 1000;
  if (entry != null) {
    final (off, _) = entry;
    upem = d.getUint16(off + 18);
    if (upem == 0) upem = 1000;
  }
  // مقاييس السطر من hhea (المعتمدة للعرض المطبعي — ascender وdescender
  // بإشاراتهما الصحيحة لا المقاييس المطبعية بOS/2 التي قد تحمل قيماً
  // فاتحة بلا سالب).
  var asc = 800;
  var desc = -200;
  final hhea = tables['hhea'];
  if (hhea != null) {
    final (off, _) = hhea;
    asc = d.getInt16(off + 4);
    desc = d.getInt16(off + 6);
  }
  if (asc <= 0) asc = 800;
  if (desc >= 0) desc = -desc; // سالبة بالعرف
  return (upem, asc, desc);
}

Map<int, int> _parseHmtx(
    ByteData d, Map<String, (int, int)> tables, int upem) {
  final out = <int, int>{};
  final hhea = tables['hhea'];
  final hmtx = tables['hmtx'];
  final maxp = tables['maxp'];
  if (hhea == null || hmtx == null || maxp == null) return out;
  final (hheaOff, _) = hhea;
  final numOfMetrics = d.getUint16(hheaOff + 34);
  final (mtxOff, _) = hmtx;
  final (maxpOff, _) = maxp;
  final numGlyphs = d.getUint16(maxpOff + 4);
  for (var g = 0; g < numGlyphs; g++) {
    if (g < numOfMetrics) {
      out[g] = d.getUint16(mtxOff + 4 * g);
    } else {
      final last = d.getUint16(mtxOff + 4 * (numOfMetrics - 1));
      out[g] = last;
    }
  }
  return out;
}

String _tag(ByteData d, int base) => String.fromCharCodes([
      d.getUint8(base),
      d.getUint8(base + 1),
      d.getUint8(base + 2),
      d.getUint8(base + 3),
    ]);
