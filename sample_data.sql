
-- Seed minimal master data and a small weekly plan plus two days of actuals

INSERT INTO projects (name, client, location, start_date, end_date)
VALUES ('Galaxy Greens Tower A', 'Galaxy Group', 'Gurugram', '2025-09-01', '2026-12-31');

INSERT INTO sites (project_id, name, address, gps_lat, gps_lng)
SELECT project_id, 'Tower A - Site 1', 'Sector 52, Gurugram', 28.451200, 77.072800 FROM projects WHERE name = 'Galaxy Greens Tower A';

INSERT INTO trades (name) VALUES ('Civil'), ('Electrical'), ('MEP'), ('Finishes');

INSERT INTO vendors (name, type) VALUES
('ABC Civil Works', 'subcontractor'),
('XYZ Electricals', 'subcontractor'),
('Prime Cement Co', 'supplier');

INSERT INTO materials (code, name, unit) VALUES
('CEM-50', 'Cement 50kg bag', 'bag'),
('SAND', 'River Sand', 'cum'),
('STEEL-12', 'TMT Steel 12mm', 'kg');

-- Map activities to trades
INSERT INTO activities (wbs_code, name, trade_id, unit)
SELECT '1.1.1', 'PCC (Plain Cement Concrete)', t.trade_id, 'cum' FROM trades t WHERE t.name = 'Civil';
INSERT INTO activities (wbs_code, name, trade_id, unit)
SELECT '1.2.1', 'Shuttering', t.trade_id, 'sqm' FROM trades t WHERE t.name = 'Civil';
INSERT INTO activities (wbs_code, name, trade_id, unit)
SELECT '1.3.1', 'Rebar Fixing', t.trade_id, 'kg' FROM trades t WHERE t.name = 'Civil';

-- Plans for a week (Mon-Sun)
WITH prj AS (
  SELECT p.project_id, s.site_id FROM projects p JOIN sites s USING(project_id)
)
INSERT INTO activity_plan (project_id, site_id, activity_id, plan_date, planned_qty, planned_crew, planned_hours)
SELECT prj.project_id, prj.site_id, a.activity_id, d::date, q.planned_qty, q.crew, q.hours
FROM prj, LATERAL (
  VALUES
  ('2025-09-15', 20.0, 8, 64.0),
  ('2025-09-16', 22.0, 8, 64.0),
  ('2025-09-17', 22.0, 8, 64.0),
  ('2025-09-18', 24.0, 8, 64.0),
  ('2025-09-19', 24.0, 8, 64.0)
) AS q(d, planned_qty, crew, hours), activities a
WHERE a.name = 'PCC (Plain Cement Concrete)';

WITH prj AS (
  SELECT p.project_id, s.site_id FROM projects p JOIN sites s USING(project_id)
)
INSERT INTO material_plan (project_id, site_id, material_id, plan_date, planned_qty)
SELECT prj.project_id, prj.site_id, m.material_id, d::date, q.planned_qty
FROM prj, LATERAL (
  VALUES
  ('2025-09-15', 400.0),
  ('2025-09-16', 420.0),
  ('2025-09-17', 420.0),
  ('2025-09-18', 450.0),
  ('2025-09-19', 450.0)
) AS q(d, planned_qty), materials m
WHERE m.code = 'CEM-50';

-- Daily actuals: activities (first two days)
WITH prj AS (
  SELECT p.project_id, s.site_id FROM projects p JOIN sites s USING(project_id)
), act AS (
  SELECT activity_id FROM activities WHERE name = 'PCC (Plain Cement Concrete)'
)
INSERT INTO activity_daily (project_id, site_id, log_date, activity_id, qty_done, area_or_segment, equipment_used, remarks)
SELECT prj.project_id, prj.site_id, '2025-09-15', act.activity_id, 18.5, 'Zone A', 'Mixer-1, Vibrator-2', 'Rain delay 1 hr'
FROM prj, act
UNION ALL
SELECT prj.project_id, prj.site_id, '2025-09-16', act.activity_id, 23.0, 'Zone B', 'Mixer-1, Vibrator-2', 'Recovered pace'
FROM prj, act;

-- Daily actuals: materials
WITH prj AS (
  SELECT p.project_id, s.site_id FROM projects p JOIN sites s USING(project_id)
), mat AS (
  SELECT material_id FROM materials WHERE code = 'CEM-50'
), vend AS (
  SELECT vendor_id FROM vendors WHERE name = 'Prime Cement Co'
)
INSERT INTO material_daily (project_id, site_id, log_date, material_id, vendor_id, qty_received, qty_issued, store_balance, remarks)
SELECT prj.project_id, prj.site_id, '2025-09-15', mat.material_id, vend.vendor_id, 380.0, 350.0, 30.0, 'Short supply 20 bags'
FROM prj, mat, vend
UNION ALL
SELECT prj.project_id, prj.site_id, '2025-09-16', mat.material_id, vend.vendor_id, 440.0, 430.0, 40.0, 'On track'
FROM prj, mat, vend;

-- Daily actuals: labour
WITH prj AS (
  SELECT p.project_id, s.site_id FROM projects p JOIN sites s USING(project_id)
), tr AS (
  SELECT trade_id FROM trades WHERE name = 'Civil'
), vend AS (
  SELECT vendor_id FROM vendors WHERE name = 'ABC Civil Works'
)
INSERT INTO labour_daily (project_id, site_id, log_date, trade_id, vendor_id, headcount, hours, overtime_hours, remarks)
SELECT prj.project_id, prj.site_id, '2025-09-15', tr.trade_id, vend.vendor_id, 10, 80.0, 0.0, 'Two masons absent'
FROM prj, tr, vend
UNION ALL
SELECT prj.project_id, prj.site_id, '2025-09-16', tr.trade_id, vend.vendor_id, 12, 96.0, 2.0, 'Overtime to catch up'
FROM prj, tr, vend;
