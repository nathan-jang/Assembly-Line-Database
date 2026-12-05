-- Example queries for the report
-- The Java app runs basically the same queries
-- Run create_schema.sql and initialize_data.sql first.
-- The insert/update/delete part at the bottom deletes its own test unit


--  basic SELECT / WHERE stuff (AS, LIKE, BETWEEN, IN, IS NULL) 

-- 1. units that aren't finished yet (Note is just a constant column)
SELECT UnitID, CurrentStationName AS Station, 'needs work' AS Note
FROM Units
WHERE OverallStatus IN ('In Progress', 'Rework');

-- 2. visits that took 30-60 min, longest ones first
SELECT LogID, UnitID, StationID, Minutes, Minutes / 60.0 AS Hours
FROM StationTrackingLogs
WHERE Minutes BETWEEN 30 AND 60
ORDER BY Minutes DESC, LogID;

-- 3. unit IDs that end in 1 (LOWER so case doesn't matter)
SELECT UnitID, OverallStatus
FROM Units
WHERE LOWER(UnitID) LIKE '%1';

-- 4. visits that are still open. have to use IS NULL here, = NULL doesn't work
--    (returns nothing with our sample data since every visit is closed)
SELECT LogID, UnitID, StationID, CheckInTime
FROM StationTrackingLogs
WHERE CheckOutTime IS NULL;

-- 5. string functions: model name in caps + first 20 chars of the description
SELECT UPPER(ModelName) AS Model, SUBSTR(Description, 1, 20) AS Short_Description,
       LENGTH(Description) AS Description_Length
FROM Products
ORDER BY ProductID;

-- 6. DISTINCT results recorded at the two testing stations (5 and 8)
SELECT DISTINCT TransitionStatus
FROM StationTrackingLogs
WHERE StationID IN (5, 8);

-- ===== joins =====

-- 7. full history of one unit, joins 3 tables
SELECT l.LogID, w.StationName, o.FirstName, o.LastName,
       l.CheckInTime, l.CheckOutTime, l.Minutes, l.TransitionStatus
FROM StationTrackingLogs l
     INNER JOIN Workstations w ON w.StationID = l.StationID
     INNER JOIN Operators o    ON o.OperatorID = l.OperatorID
WHERE l.UnitID = 'U-002'
ORDER BY l.CheckInTime;

-- 8. how many visits each operator logged. LEFT JOIN so people with
--    no visits still show up with 0
SELECT o.OperatorID, o.FirstName, o.LastName, COUNT(l.LogID) AS Visits
FROM Operators o LEFT OUTER JOIN StationTrackingLogs l ON l.OperatorID = o.OperatorID
GROUP BY o.OperatorID, o.FirstName, o.LastName
ORDER BY Visits DESC, o.OperatorID;

-- 9. self join: pairs of units that are the same product.
--    u1 < u2 so we don't get (a,a) or the same pair twice
SELECT u1.UnitID AS Unit1, u2.UnitID AS Unit2, u1.ProductID
FROM Units u1 INNER JOIN Units u2
     ON u1.ProductID = u2.ProductID AND u1.UnitID < u2.UnitID;

-- ===== subqueries / set operations =====

-- 10. units that failed at some station at least once
SELECT UnitID, OverallStatus
FROM Units
WHERE UnitID IN (SELECT UnitID FROM StationTrackingLogs WHERE TransitionStatus = 'Failed');

-- 11. the longest visit (subquery returns one value)
SELECT LogID, UnitID, StationID, Minutes
FROM StationTrackingLogs
WHERE Minutes >= (SELECT MAX(Minutes) FROM StationTrackingLogs);

-- 12. products that have a unit on the line right now
SELECT p.ProductID, p.ModelName
FROM Products p
WHERE EXISTS (SELECT u.UnitID FROM Units u
              WHERE u.ProductID = p.ProductID AND u.OverallStatus <> 'Completed');

-- 13. supervisors who never logged a visit themselves
SELECT o.OperatorID, o.FirstName, o.LastName
FROM Operators o
WHERE o.Role = 'Supervisor'
  AND NOT EXISTS (SELECT l.LogID FROM StationTrackingLogs l WHERE l.OperatorID = o.OperatorID);

-- 14. units in rework OR with an open defect (UNION removes duplicates)
(SELECT UnitID FROM Units WHERE OverallStatus = 'Rework')
UNION
(SELECT l.UnitID FROM Defects d INNER JOIN StationTrackingLogs l ON l.LogID = d.LogID
 WHERE d.IsResolved = FALSE);

-- ===== aggregates, GROUP BY, HAVING =====

-- 15. avg/min/max minutes at each station
SELECT w.StationName, COUNT(*) AS Visits, ROUND(AVG(l.Minutes), 1) AS Avg_Min,
       MIN(l.Minutes) AS Min_Min, MAX(l.Minutes) AS Max_Min
FROM StationTrackingLogs l INNER JOIN Workstations w ON w.StationID = l.StationID
GROUP BY w.StationID, w.StationName
ORDER BY w.StationID;

-- 16. stations where the average visit is over 25 min
SELECT w.StationName, ROUND(AVG(l.Minutes), 1) AS Avg_Min
FROM StationTrackingLogs l INNER JOIN Workstations w ON w.StationID = l.StationID
GROUP BY w.StationName
HAVING AVG(l.Minutes) > 25;

-- 17. querying the views, works the same as a table
SELECT * FROM StationTimeStats ORDER BY StationID;
SELECT * FROM UnitBuildTimes ORDER BY WorkMinutes DESC;

-- ===== insert / update / delete in a transaction =====

BEGIN TRANSACTION;

-- 18. add a test unit and check it in at Assembly (new LogID = max + 1)
INSERT INTO Units (UnitID, ProductID, CurrentStationName, OverallStatus)
VALUES ('U-099', 3, 'Assembly', 'In Progress');

INSERT INTO StationTrackingLogs (LogID, UnitID, StationID, OperatorID, CheckInTime, Notes)
VALUES ((SELECT MAX(LogID) + 1 FROM StationTrackingLogs), 'U-099', 1, 1, '2026-12-01 08:00', 'Started build');

-- 19. check it out (passed, 25 min) and move it to the next station
UPDATE StationTrackingLogs
SET CheckOutTime = '2026-12-01 08:25', Minutes = 25, TransitionStatus = 'Passed'
WHERE UnitID = 'U-099' AND CheckOutTime IS NULL;

UPDATE Units SET CurrentStationName = 'Soldering' WHERE UnitID = 'U-099';

-- 20. delete the test unit again. its log rows get deleted too (cascade)
DELETE FROM Units WHERE UnitID = 'U-099';

COMMIT;

-- 21. this one is SUPPOSED to fail, you can't delete a product that units
--     still use. commented out so the script doesn't stop here
-- DELETE FROM Products WHERE ProductID = 1;   -- error: violates foreign key constraint
