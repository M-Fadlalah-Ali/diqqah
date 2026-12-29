# أرشيف السكربتات — لمرة واحدة انتهت

نُقلت هنا بس425 (2026-12-29 — بأمر المالك «أرشفة السكربتات المنتهية»). هذه الملفات أدت غرضها في جلستها ولم يعد الفحص الآلي ولا أي أداة حية يستدعيها. تبقى في تاريخ المستودع كما هي، وإن احتيج أحدها يُعاد إلى `scripts/` لحظة استعماله.

**الأدوات الحية في `scripts/` وحدها:**

| الفئة | الملفات |
|---|---|
| حراس الفحص الآلي (ci.yml) | `secret_scan.py`، `verify_core_metrics.py`، `no_embedded_text_s232.py`، `l10n_parity_s238.py`، `no_explanations_s309.py`، `no_engine_arabic_s369.py`، `verify_build_markers.py` |
| وحدات وبيانات تعتمد عليها الحراس | `s232_extract_strings.py` (مستوردة من حارسَي النصوص وعربية المحرك — أُرشفت خطأً مرة فأُعيدت: لا تُنقل)، `engine_arabic_baseline_s369.json` (خط الأساس) |
| أدوات الجلسة والبناء | `ci_status.sh`، `ci_failure.sh`، `poll_gh_run.sh`، `parse_apk_version_s231.py`، `bracket_check_s198.py` |
| مولدات حية | `gen_error_reference.py`، `build_merged_docs.py`، `gen_s369_l10n.py`، `gen_s238_delegates.py`، `gen_iso4217_catalog.py` |
| محولات الوثائق (مؤجلة بكلمة المالك إلى المرحلة النهائية) | `md2html_docs.js`، `md2html_v201.js`، `md2docx_docs.js`، `md2docx_v201.js`، `html2pdf_v201.js` |

**ما هنا (68 ملفاً):** أدوات التحقق البايتي القديمة لكل بناء (`verify_b40..b77_markers.py` و`probe_b57..b60_markers.py`) وبيانات التقسيم (`split_surface_v42..v48.json`) وصور المعاينة القديمة وسكربتات التوثيق لمرة واحدة (`doc_batch_*` و`doc_s20x_*`) ومولدات الأيقونات والشاشة الافتتاحية لمرة واحدة وأدوات إصلاح وتنظيم قديمة (`apply_v101` و`reorg_folders_s325` ونحوها).

**قاعدة قبل أرشفة أي سكربت جديد:** ابحث عن اسمه في `.github/workflows/` وفي `scripts/*.py|sh` (بما فيه الاستيراد بلا مسار `scripts/`) وفي `packages/` — فإن لم يُذكر في شيء منها جاز أرشفته.
