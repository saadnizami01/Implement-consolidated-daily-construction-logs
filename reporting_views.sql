
-- Views for day vs plan, week aggregation, and simple KPIs/alerts

-- Activity: daily variance vs plan
CREATE OR REPLACE VIEW v_activity_day_vs_plan AS
SELECT
  ap.project_id,
  ap.site_id,
  ap.activity_id,
  ap.plan_date AS date,
  COALESCE(ap.planned_qty,0) AS planned_qty,
  COALESCE(SUM(ad.qty_done),0) AS actual_qty,
  COALESCE(SUM(ad.qty_done),0) - COALESCE(ap.planned_qty,0) AS variance_qty
FROM activity_plan ap
LEFT JOIN activity_daily ad
  ON ap.project_id = ad.project_id
  AND ap.site_id = ad.site_id
  AND ap.activity_id = ad.activity_id
  AND ap.plan_date = ad.log_date
GROUP BY ap.project_id, ap.site_id, ap.activity_id, ap.plan_date, ap.planned_qty;

-- Material: daily variance vs plan (received/issued)
CREATE OR REPLACE VIEW v_material_day_vs_plan AS
SELECT
  mp.project_id,
  mp.site_id,
  mp.material_id,
  mp.plan_date AS date,
  COALESCE(mp.planned_qty,0) AS planned_qty,
  COALESCE(SUM(md.qty_received),0) AS received_qty,
  COALESCE(SUM(md.qty_issued),0) AS issued_qty,
  COALESCE(SUM(md.qty_received),0) - COALESCE(mp.planned_qty,0) AS variance_received,
  COALESCE(SUM(md.qty_issued),0) - COALESCE(mp.planned_qty,0) AS variance_issued
FROM material_plan mp
LEFT JOIN material_daily md
  ON mp.project_id = md.project_id
  AND mp.site_id = md.site_id
  AND mp.material_id = md.material_id
  AND mp.plan_date = md.log_date
GROUP BY mp.project_id, mp.site_id, mp.material_id, mp.plan_date, mp.planned_qty;

-- Labour utilization by day
CREATE OR REPLACE VIEW v_labour_day AS
SELECT
  ld.project_id,
  ld.site_id,
  ld.trade_id,
  ld.log_date AS date,
  SUM(ld.headcount) AS headcount,
  SUM(ld.hours) AS hours,
  SUM(ld.overtime_hours) AS overtime_hours
FROM labour_daily ld
GROUP BY ld.project_id, ld.site_id, ld.trade_id, ld.log_date;

-- Simple KPIs: productivity (qty per labour hour) for an activity per day
CREATE OR REPLACE VIEW v_activity_productivity AS
SELECT
  a.project_id,
  a.site_id,
  a.activity_id,
  a.date,
  a.actual_qty,
  COALESCE(l.hours, 0) AS labour_hours,
  CASE WHEN COALESCE(l.hours,0) > 0 THEN a.actual_qty / l.hours ELSE NULL END AS qty_per_hour
FROM v_activity_day_vs_plan a
LEFT JOIN (
  SELECT ld.project_id, ld.site_id, tr.trade_id, ld.log_date, SUM(ld.hours) AS hours
  FROM labour_daily ld
  JOIN activities act ON act.trade_id = ld.trade_id
  JOIN trades tr ON tr.trade_id = ld.trade_id
  GROUP BY ld.project_id, ld.site_id, tr.trade_id, ld.log_date
) l
  ON a.project_id = l.project_id AND a.site_id = l.site_id AND a.date = l.log_date
JOIN activities act ON act.activity_id = a.activity_id AND act.trade_id = l.trade_id;

-- Alerts: underperformance or overconsumption
CREATE OR REPLACE VIEW v_daily_alerts AS
WITH act_var AS (
  SELECT *, CASE WHEN variance_qty < 0 THEN 'Activity shortfall' END AS alert_type
  FROM v_activity_day_vs_plan
  WHERE variance_qty < 0
), mat_var AS (
  SELECT *, CASE WHEN variance_issued > 0 THEN 'Material over-issue' END AS alert_type
  FROM v_material_day_vs_plan
  WHERE variance_issued > 0
)
SELECT 'activity' AS category, project_id, site_id, date, alert_type, activity_id::text AS ref_id
FROM act_var
UNION ALL
SELECT 'material' AS category, project_id, site_id, date, alert_type, material_id::text AS ref_id
