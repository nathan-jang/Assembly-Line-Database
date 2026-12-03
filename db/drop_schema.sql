-- drop_schema.sql
-- Drops all the views and tables (this deletes all the data too!)
-- so create_schema.sql can build everything again from scratch.
-- Only run it if the tables already exist, otherwise you'll get errors.
-- Order matters: views first, then the tables that have foreign keys,
-- then the tables they point to.
DROP VIEW UnitBuildTimes;
DROP VIEW StationTimeStats;
DROP TABLE Defects;
DROP TABLE StationTrackingLogs;
DROP TABLE Units;
DROP TABLE Operators;
DROP TABLE Workstations;
DROP TABLE Products;
