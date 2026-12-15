SELECT COUNT(*) AS reports_before FROM oiaz.report;
SELECT severity, COUNT(*) AS rows_count
FROM oiaz.report GROUP BY severity ORDER BY severity;

BEGIN;
UPDATE oiaz.report SET severity = 3;
SELECT report_id, report_code, severity
FROM oiaz.report
ORDER BY report_id;
ROLLBACK;

SELECT COUNT(*) AS reports_after FROM oiaz.report;
SELECT severity, COUNT(*) AS rows_count
FROM oiaz.report GROUP BY severity ORDER BY severity;
