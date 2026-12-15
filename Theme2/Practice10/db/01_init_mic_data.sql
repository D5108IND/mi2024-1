-- Початкові умовні навчальні дані. Скрипт можна запускати повторно.
INSERT INTO oiaz.unit (unit_code, unit_name, description)
VALUES
    ('MIC-01', 'Навчальний аналітичний підрозділ 01', 'Умовне джерело звітності'),
    ('MIC-02', 'Навчальний аналітичний підрозділ 02', 'Умовне джерело звітності')
ON CONFLICT (unit_code) DO NOTHING;

INSERT INTO oiaz.report
    (report_code, unit_id, report_date, direction, title, summary, severity)
SELECT v.report_code, u.unit_id, CURRENT_DATE - v.days_ago,
       v.direction, v.title, v.summary, v.severity
FROM (VALUES
    ('SEED-MIC-001', 'MIC-01', 3, 'Східний', 'Навчальне зведення: виробництво',
     'Умовні агреговані показники виробництва за період.', 2),
    ('SEED-MIC-002', 'MIC-02', 2, 'Східний', 'Навчальне зведення: використання',
     'Умовні агреговані показники використання за період.', 2),
    ('SEED-MIC-003', 'MIC-01', 1, 'Південний', 'Навчальне зведення: надходження',
     'Умовні агреговані показники надходження за період.', 1)
) AS v(report_code, unit_code, days_ago, direction, title, summary, severity)
JOIN oiaz.unit u ON u.unit_code = v.unit_code
ON CONFLICT (report_code) DO NOTHING;

INSERT INTO oiaz.report_item (report_id, weapon_type, item_category, quantity, note)
SELECT r.report_id, v.weapon_type, v.item_category, v.quantity, v.note
FROM (VALUES
    ('SEED-MIC-001', 'Умовний тип А', 'production', 80, 'Навчальне значення'),
    ('SEED-MIC-001', 'Умовний тип Б', 'receipt',    20, 'Навчальне значення'),
    ('SEED-MIC-002', 'Умовний тип В', 'usage',      45, 'Навчальне значення'),
    ('SEED-MIC-003', 'Умовний тип Г', 'receipt',    15, 'Навчальне значення')
) AS v(report_code, weapon_type, item_category, quantity, note)
JOIN oiaz.report r ON r.report_code = v.report_code
ON CONFLICT (report_id, weapon_type) DO NOTHING;

SELECT r.report_code, r.report_date, r.direction, u.unit_code,
       ri.weapon_type, ri.item_category, ri.quantity, r.severity
FROM oiaz.report r
JOIN oiaz.unit u USING (unit_id)
LEFT JOIN oiaz.report_item ri USING (report_id)
WHERE r.report_code LIKE 'SEED-MIC-%'
ORDER BY r.report_date, r.report_code, ri.weapon_type;
