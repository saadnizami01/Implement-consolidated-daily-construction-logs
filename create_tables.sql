
-- Schema: Construction Daily Logs (Projects, Plans, Daily Actuals)
-- Compatible with PostgreSQL 13+

-- Drop tables if exist (idempotent dev setup)
DROP TABLE IF EXISTS labour_daily CASCADE;
DROP TABLE IF EXISTS material_daily CASCADE;
DROP TABLE IF EXISTS activity_daily CASCADE;
DROP TABLE IF EXISTS material_plan CASCADE;
DROP TABLE IF EXISTS activity_plan CASCADE;
DROP TABLE IF EXISTS materials CASCADE;
DROP TABLE IF EXISTS activities CASCADE;
DROP TABLE IF EXISTS vendors CASCADE;
DROP TABLE IF EXISTS trades CASCADE;
DROP TABLE IF EXISTS sites CASCADE;
DROP TABLE IF EXISTS projects CASCADE;

-- Dimensions
CREATE TABLE projects (
  project_id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  client TEXT,
  location TEXT,
  start_date DATE,
  end_date DATE
);

CREATE TABLE sites (
  site_id SERIAL PRIMARY KEY,
  project_id INT NOT NULL REFERENCES projects(project_id),
  name TEXT NOT NULL,
  address TEXT,
  gps_lat NUMERIC(9,6),
  gps_lng NUMERIC(9,6)
);

CREATE TABLE trades (
  trade_id SERIAL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);

CREATE TABLE vendors (
  vendor_id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT CHECK (type IN ('subcontractor','supplier'))
);

CREATE TABLE materials (
  material_id SERIAL PRIMARY KEY,
  code TEXT UNIQUE,
  name TEXT NOT NULL,
  unit TEXT NOT NULL
);

CREATE TABLE activities (
  activity_id SERIAL PRIMARY KEY,
  wbs_code TEXT,
  name TEXT NOT NULL,
  trade_id INT REFERENCES trades(trade_id),
  unit TEXT NOT NULL
);

-- Plans (Fact tables: planned quantities)
CREATE TABLE activity_plan (
  plan_id SERIAL PRIMARY KEY,
  project_id INT NOT NULL REFERENCES projects(project_id),
  site_id INT NOT NULL REFERENCES sites(site_id),
  activity_id INT NOT NULL REFERENCES activities(activity_id),
  plan_date DATE NOT NULL,
  planned_qty NUMERIC(14,3) DEFAULT 0,
  planned_crew INT,
  planned_hours NUMERIC(10,2)
);
CREATE INDEX idx_activity_plan_date ON activity_plan(plan_date);
CREATE INDEX idx_activity_plan_keys ON activity_plan(project_id, site_id, activity_id);

CREATE TABLE material_plan (
  plan_id SERIAL PRIMARY KEY,
  project_id INT NOT NULL REFERENCES projects(project_id),
  site_id INT NOT NULL REFERENCES sites(site_id),
  material_id INT NOT NULL REFERENCES materials(material_id),
  plan_date DATE NOT NULL,
  planned_qty NUMERIC(14,3) DEFAULT 0
);
CREATE INDEX idx_material_plan_date ON material_plan(plan_date);
CREATE INDEX idx_material_plan_keys ON material_plan(project_id, site_id, material_id);

-- Daily Actuals
CREATE TABLE activity_daily (
  log_id SERIAL PRIMARY KEY,
  project_id INT NOT NULL REFERENCES projects(project_id),
  site_id INT NOT NULL REFERENCES sites(site_id),
  log_date DATE NOT NULL,
  activity_id INT NOT NULL REFERENCES activities(activity_id),
  qty_done NUMERIC(14,3) DEFAULT 0,
  area_or_segment TEXT,
  equipment_used TEXT,
  remarks TEXT
);
CREATE INDEX idx_activity_daily_date ON activity_daily(log_date);
CREATE INDEX idx_activity_daily_keys ON activity_daily(project_id, site_id, activity_id);

CREATE TABLE material_daily (
  log_id SERIAL PRIMARY KEY,
  project_id INT NOT NULL REFERENCES projects(project_id),
  site_id INT NOT NULL REFERENCES sites(site_id),
  log_date DATE NOT NULL,
  material_id INT NOT NULL REFERENCES materials(material_id),
  vendor_id INT REFERENCES vendors(vendor_id),
  qty_received NUMERIC(14,3) DEFAULT 0,
  qty_issued NUMERIC(14,3) DEFAULT 0,
  store_balance NUMERIC(14,3),
  remarks TEXT
);
CREATE INDEX idx_material_daily_date ON material_daily(log_date);
CREATE INDEX idx_material_daily_keys ON material_daily(project_id, site_id, material_id);

CREATE TABLE labour_daily (
  log_id SERIAL PRIMARY KEY,
  project_id INT NOT NULL REFERENCES projects(project_id),
  site_id INT NOT NULL REFERENCES sites(site_id),
  log_date DATE NOT NULL,
  trade_id INT NOT NULL REFERENCES trades(trade_id),
  vendor_id INT REFERENCES vendors(vendor_id),
  headcount INT DEFAULT 0,
  hours NUMERIC(10,2) DEFAULT 0,
  overtime_hours NUMERIC(10,2) DEFAULT 0,
  remarks TEXT
);
CREATE INDEX idx_labour_daily_date ON labour_daily(log_date);
CREATE INDEX idx_labour_daily_keys ON labour_daily(project_id, site_id, trade_id);

-- Convenience: ensure uniqueness for plan per day per site per item
CREATE UNIQUE INDEX uq_activity_plan_day ON activity_plan(project_id, site_id, activity_id, plan_date);
CREATE UNIQUE INDEX uq_material_plan_day ON material_plan(project_id, site_id, material_id, plan_date);
