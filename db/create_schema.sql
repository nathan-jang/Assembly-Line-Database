-- create_schema.sql
-- Assembly Line Workstation & Unit Tracking DB (PostgreSQL)
-- Nathan Jang, Shoei Nakayama
--
-- Makes all the tables, constraints, indexes and views.
-- If the tables are already there, run drop_schema.sql first.
-- After this, run initialize_data.sql to fill in the sample data.


-- Products = the different models we build on the line
CREATE TABLE Products (
    ProductID   INT          PRIMARY KEY,
    ModelName   VARCHAR(100) NOT NULL UNIQUE,
    Description TEXT         NOT NULL
);

-- Workstations on the floor. We use StationID as the order of the line
-- too, so station 1 is the first one a unit goes to.
-- The 'Rework' type is just the repair bench. Units only go there if they
-- fail somewhere, otherwise they skip it.
CREATE TABLE Workstations (
    StationID           INT          PRIMARY KEY,
    StationName         VARCHAR(100) NOT NULL UNIQUE,
    StationType         VARCHAR(20)  NOT NULL DEFAULT 'Production'
        CHECK (StationType IN ('Production', 'Rework'))
);

-- People who work the stations (operators or supervisors)
CREATE TABLE Operators (
    OperatorID INT         PRIMARY KEY,
    FirstName  VARCHAR(50) NOT NULL,
    LastName   VARCHAR(50) NOT NULL,
    Role       VARCHAR(20) NOT NULL DEFAULT 'Operator'
        CHECK (Role IN ('Operator', 'Supervisor'))
);

-- Units = each physical item being built.
-- We point to the current station by name instead of ID (name is UNIQUE so
-- this works). ON UPDATE CASCADE means if a station gets renamed, the units
-- sitting there get the new name automatically.
-- Finished units just stay at 'Shipping Dock'.
CREATE TABLE Units (
    UnitID             VARCHAR(50)  PRIMARY KEY,
    ProductID          INT          NOT NULL,
    CurrentStationName VARCHAR(100) NOT NULL,
    OverallStatus      VARCHAR(30)  NOT NULL DEFAULT 'In Progress'
        CHECK (OverallStatus IN ('In Progress', 'Completed', 'Rework')),
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID),
    FOREIGN KEY (CurrentStationName) REFERENCES Workstations(StationName)
        ON UPDATE CASCADE
);

-- One row every time a unit visits a station.
-- LogID is just an INT (we didn't cover SERIAL in class), so when we add
-- a new visit we use MAX(LogID) + 1.
-- CheckOutTime and Minutes stay NULL while the unit is still at the station.
-- Minutes = how long it was there, filled in when it checks out.
-- If a unit gets deleted its history goes with it (ON DELETE CASCADE),
-- mostly so a supervisor can clean up a unit that was entered by mistake.
CREATE TABLE StationTrackingLogs (
    LogID            INT         PRIMARY KEY,
    UnitID           VARCHAR(50) NOT NULL,
    StationID        INT         NOT NULL,
    OperatorID       INT         NOT NULL,
    CheckInTime      TIMESTAMP   NOT NULL,
    CheckOutTime     TIMESTAMP   NULL,
    Minutes          INT         NULL CHECK (Minutes >= 0),
    TransitionStatus VARCHAR(30) NOT NULL DEFAULT 'In Progress'
        CHECK (TransitionStatus IN ('In Progress', 'Passed', 'Failed')),
    Notes            TEXT        NOT NULL DEFAULT '',
    FOREIGN KEY (UnitID)     REFERENCES Units(UnitID) ON DELETE CASCADE,
    FOREIGN KEY (StationID)  REFERENCES Workstations(StationID),
    FOREIGN KEY (OperatorID) REFERENCES Operators(OperatorID),
    -- either the visit is still open (nothing filled in yet), or it's
    -- closed and has a check-out time, minutes, and Passed/Failed
    CHECK (
        (CheckOutTime IS NULL AND Minutes IS NULL AND TransitionStatus = 'In Progress')
        OR
        (CheckOutTime IS NOT NULL AND Minutes IS NOT NULL
         AND CheckOutTime >= CheckInTime AND TransitionStatus <> 'In Progress')
    )
);

-- Defects found during a visit. One visit can have more than one defect.
-- DefectID is a plain INT, same idea as LogID.
CREATE TABLE Defects (
    DefectID   INT          PRIMARY KEY,
    LogID      INT          NOT NULL,
    DefectType VARCHAR(100) NOT NULL,
    IsResolved BOOLEAN      NOT NULL DEFAULT FALSE,
    FOREIGN KEY (LogID) REFERENCES StationTrackingLogs(LogID) ON DELETE CASCADE
);


-- indexes on the columns we search/join on the most
CREATE INDEX UnitStationInd ON Units(CurrentStationName);
CREATE INDEX LogUnitInd     ON StationTrackingLogs(UnitID);
CREATE INDEX LogStationInd  ON StationTrackingLogs(StationID);
CREATE INDEX DefectLogInd   ON Defects(LogID);


-- Views for the reports

-- avg / min / max time spent at each station.
-- LEFT JOIN so stations with no finished visits still show up (with 0 visits)
CREATE VIEW StationTimeStats AS
SELECT w.StationID,
       w.StationName,
       COUNT(l.LogID)         AS Visits,
       ROUND(AVG(l.Minutes), 1) AS AvgMinutes,
       MIN(l.Minutes)         AS MinMinutes,
       MAX(l.Minutes)         AS MaxMinutes
FROM Workstations w LEFT OUTER JOIN StationTrackingLogs l
     ON l.StationID = w.StationID AND l.CheckOutTime IS NOT NULL
GROUP BY w.StationID, w.StationName;

-- start/finish time and total work minutes for each completed unit
CREATE VIEW UnitBuildTimes AS
SELECT u.UnitID,
       p.ModelName,
       MIN(l.CheckInTime)  AS Started,
       MAX(l.CheckOutTime) AS Finished,
       SUM(l.Minutes)      AS WorkMinutes,
       COUNT(l.LogID)      AS StationVisits
FROM Units u
     INNER JOIN Products p            ON p.ProductID = u.ProductID
     INNER JOIN StationTrackingLogs l ON l.UnitID = u.UnitID
WHERE u.OverallStatus = 'Completed'
GROUP BY u.UnitID, p.ModelName;
