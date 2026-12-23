-- Run only in an isolated test schema with schema already installed.
-- CREATE TABLE LIKE copies columns and indexes but not foreign keys.
CREATE TABLE perf_task LIKE research_task;
INSERT INTO perf_task(research_task_task_id,milestone_milestone_id,research_task_task_name,research_task_task_description,research_task_due_date,research_task_task_status)
WITH digits AS (SELECT 0 n UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9),
nums AS (SELECT a.n+10*b.n+100*c.n+1000*d.n+10000*e.n AS n FROM digits a CROSS JOIN digits b CROSS JOIN digits c CROSS JOIN digits d CROSS JOIN digits e)
SELECT n+1,1,CONCAT('task ',n),'synthetic task description',DATE_ADD('2026-01-01',INTERVAL (FLOOR(n/10) MOD 365) DAY),IF(n MOD 10=0,'pending','completed') FROM nums;
ANALYZE TABLE perf_task;
SELECT COUNT(*) AS total_rows FROM perf_task;
SELECT COUNT(*) AS matched_rows FROM perf_task WHERE research_task_task_status='pending' AND research_task_due_date BETWEEN '2026-12-01' AND '2026-12-07';
SELECT 'Full scan (ignore existing composite index)' AS test;
EXPLAIN ANALYZE SELECT COUNT(*) FROM perf_task IGNORE INDEX(IX_task_status_due) WHERE research_task_task_status='pending' AND research_task_due_date BETWEEN '2026-12-01' AND '2026-12-07';
SELECT 'Optimizer chooses index' AS test;
EXPLAIN ANALYZE SELECT COUNT(*) FROM perf_task WHERE research_task_task_status='pending' AND research_task_due_date BETWEEN '2026-12-01' AND '2026-12-07';
