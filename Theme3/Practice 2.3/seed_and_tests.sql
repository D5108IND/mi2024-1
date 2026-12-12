-- Умовні навчальні дані. Не містять реальних службових відомостей.
BEGIN;

INSERT INTO units (unit_id, unit_code, name, location) VALUES
(1, 'UNIT-001', 'Навчальний підрозділ 1', 'Навчальна локація А'),
(2, 'UNIT-002', 'Навчальний підрозділ 2', 'Навчальна локація Б'),
(3, 'UNIT-003', 'Навчальний підрозділ 3', 'Навчальна локація В');

INSERT INTO equipment (equipment_id, name, type, status, service_date, unit_id) VALUES
(1, 'Навчальний автомобіль 1', 'Автомобіль', 'Справний', '2026-11-01', 1),
(2, 'Навчальний автомобіль 2', 'Вантажний автомобіль', 'На обслуговуванні', '2026-10-15', 1),
(3, 'Навчальний автомобіль 3', 'Автомобіль', 'Справний', '2026-11-20', 2);

INSERT INTO personnel (personnel_id, full_name, rank, role, unit_id) VALUES
(1, 'Іваненко Іван Іванович', 'Капітан', 'Командир', 1),
(2, 'Петренко Петро Петрович', 'Сержант', 'Водій', 1),
(3, 'Коваленко Олег Олегович', 'Лейтенант', 'Командир', 2),
(4, 'Мельник Андрій Андрійович', 'Солдат', 'Водій', 2);

INSERT INTO routes (route_id, origin, destination, distance_km) VALUES
(1, 'Навчальний пункт А', 'Навчальний пункт Б', 25.50),
(2, 'Навчальний пункт Б', 'Навчальний пункт В', 40.00),
(3, 'Навчальний пункт В', 'Навчальний пункт Г', 15.00);

INSERT INTO equipment_routes (equipment_id, route_id, execution_date) VALUES
(1, 1, '2026-12-01'),
(1, 2, '2026-12-02'),
(2, 3, '2026-12-03'),
(3, 1, '2026-12-04');

INSERT INTO reports (report_id, title, report_date, content, unit_id) VALUES
(1, 'Навчальний звіт 1', '2026-12-01', 'Умовний звіт про стан облікових даних.', 1),
(2, 'Навчальний звіт 2', '2026-12-02', 'Умовний звіт про технічний стан майна.', 2);

INSERT INTO report_routes (report_id, route_id) VALUES
(1, 1), (1, 2), (2, 3);

INSERT INTO operations (operation_id, name, plan, result, status, start_date, end_date, unit_id) VALUES
(1, 'Перевірка облікових даних', 'Звірити умовні записи.', 'Перевірку завершено.', 'Завершено', '2026-12-01', '2026-12-02', 1),
(2, 'Оновлення навчального реєстру', 'Оновити тестові записи.', NULL, 'Заплановано', '2026-12-05', NULL, 2);

INSERT INTO equipment_passports (passport_id, equipment_id, passport_number, issue_date) VALUES
(1, 1, 'EDU-PASS-001', '2026-01-10'),
(2, 2, 'EDU-PASS-002', '2026-02-15');

-- Узгоджуємо лічильники identity після явного зазначення ID.
SELECT setval(pg_get_serial_sequence('units','unit_id'), (SELECT MAX(unit_id) FROM units));
SELECT setval(pg_get_serial_sequence('equipment','equipment_id'), (SELECT MAX(equipment_id) FROM equipment));
SELECT setval(pg_get_serial_sequence('personnel','personnel_id'), (SELECT MAX(personnel_id) FROM personnel));
SELECT setval(pg_get_serial_sequence('routes','route_id'), (SELECT MAX(route_id) FROM routes));
SELECT setval(pg_get_serial_sequence('reports','report_id'), (SELECT MAX(report_id) FROM reports));
SELECT setval(pg_get_serial_sequence('operations','operation_id'), (SELECT MAX(operation_id) FROM operations));
SELECT setval(pg_get_serial_sequence('equipment_passports','passport_id'), (SELECT MAX(passport_id) FROM equipment_passports));

COMMIT;

-- 1. Підрозділи та закріплена техніка.
SELECT u.unit_code, u.name AS unit_name, e.name AS equipment_name,
       e.type, e.status, e.service_date
FROM units u
JOIN equipment e ON e.unit_id = u.unit_id
ORDER BY u.unit_id, e.equipment_id;

-- 2. Особовий склад за підрозділами.
SELECT p.full_name, p.rank, p.role, u.name AS unit_name
FROM personnel p
JOIN units u ON u.unit_id = p.unit_id
ORDER BY u.unit_id, p.personnel_id;

-- 3. Техніка та пов'язані з нею маршрути (M:N).
SELECT e.name AS equipment_name, r.origin, r.destination,
       r.distance_km, er.execution_date
FROM equipment_routes er
JOIN equipment e ON e.equipment_id = er.equipment_id
JOIN routes r ON r.route_id = er.route_id
ORDER BY e.equipment_id, r.route_id;

-- 4. Звіти, підрозділи та маршрути (LEFT JOIN залишає звіти без маршрутів).
SELECT rp.title, rp.report_date, u.name AS unit_name,
       r.origin, r.destination
FROM reports rp
JOIN units u ON u.unit_id = rp.unit_id
LEFT JOIN report_routes rr ON rr.report_id = rp.report_id
LEFT JOIN routes r ON r.route_id = rr.route_id
ORDER BY rp.report_date, rp.report_id;

-- 5. Стан виконання операцій.
SELECT o.name AS operation_name, u.name AS unit_name,
       o.status, o.start_date, o.end_date, o.result
FROM operations o
JOIN units u ON u.unit_id = o.unit_id
ORDER BY o.operation_id;

-- 6. Перевірка зв'язку 1:1: паспорт та одиниця техніки.
SELECT e.name AS equipment_name, ep.passport_number, ep.issue_date
FROM equipment e
LEFT JOIN equipment_passports ep ON ep.equipment_id = e.equipment_id
ORDER BY e.equipment_id;

-- 7. Контроль кількості записів у головних таблицях.
SELECT 'units' AS table_name, COUNT(*) AS records FROM units
UNION ALL SELECT 'equipment', COUNT(*) FROM equipment
UNION ALL SELECT 'personnel', COUNT(*) FROM personnel
UNION ALL SELECT 'routes', COUNT(*) FROM routes
UNION ALL SELECT 'reports', COUNT(*) FROM reports
UNION ALL SELECT 'operations', COUNT(*) FROM operations;
