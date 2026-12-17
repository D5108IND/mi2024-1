-- LIVE DEMO: Theme 2, Lesson 10, Variant 2
-- Run after 00_schema.sql, 01_init_mic_data.sql and 02_mic_analytics.sql.
-- All records and values below are synthetic educational examples only.
-- Safe for demonstration: the CALL is wrapped in a transaction and rolled back.

-- 1. Confirm that the training objects and seed data exist.
SELECT 'units' AS object_name, COUNT(*) AS rows_count FROM oiaz.unit
UNION ALL
SELECT 'reports', COUNT(*) FROM oiaz.report
UNION ALL
SELECT 'report_items', COUNT(*) FROM oiaz.report_item;

-- 2. Demonstrate the analytical function.
-- Expected: one of the three explanatory text conclusions.
SELECT oiaz.fn_missile_stockpile_balance('Східний', 14) AS analytical_conclusion;

-- 3. Demonstrate the stored procedure.
-- The transaction is rolled back at the end, so the demonstration row is not retained.
BEGIN;

CALL oiaz.sp_submit_mic_assessment(
    (SELECT unit_id FROM oiaz.unit WHERE unit_code = 'MIC-01'),
    'Демонстраційний напрямок',
    CURRENT_DATE,
    'LIVE DEMO — пакетне внесення JSONB',
    'Умовний приклад для захисту практичної роботи.',
    '[
      {"weapon_type":"Демонстраційний тип 1","category":"production","quantity":125},
      {"weapon_type":"Демонстраційний тип 2","category":"receipt","quantity":20},
      {"weapon_type":"Демонстраційний тип 3","category":"usage","quantity":15}
    ]'::jsonb,
    100
);

-- Show the inserted training report and its items while the transaction is open.
SELECT r.report_id, r.report_code, r.direction, r.title, r.severity,
       ri.weapon_type, ri.item_category, ri.quantity
FROM oiaz.report r
JOIN oiaz.report_item ri USING (report_id)
WHERE r.title = 'LIVE DEMO — пакетне внесення JSONB'
ORDER BY ri.report_item_id;

-- Verify automatic severity: production=125 exceeds threshold=100, so severity=3.
SELECT report_code, severity,
       CASE WHEN severity = 3 THEN 'PASS: критичний рівень встановлено'
            ELSE 'CHECK: перевірте поріг і суму production' END AS check_result
FROM oiaz.report
WHERE title = 'LIVE DEMO — пакетне внесення JSONB';

ROLLBACK;

-- 4. Verify that the demonstration report was rolled back.
SELECT COUNT(*) AS demo_rows_remaining
FROM oiaz.report
WHERE title = 'LIVE DEMO — пакетне внесення JSONB';
-- Expected result: 0.

-- 5. Run validation tests separately:
-- Open and execute tests/04_validation_tests.sql.
-- Expected Messages tab notices include PASS for positive and negative cases.
-- The test script ends with ROLLBACK.

-- 6. Demonstrate TCL separately:
-- Open and execute tests/03_tcl_rollback_recovery.sql.
-- Compare reports_before with reports_after and severity counts before/after.
-- They should match because the UPDATE is rolled back.
