package assemblyline;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

// All the SQL the program runs is in this class. The SELECT methods return a list of String arrays (first one is the
// column names). Insert/update/delete return how many rows changed. 
// Anything the user types goes in through a PreparedStatement "?" sothere's no SQL injection.

public class UnitDAO {

    private final Connection conn;

    public UnitDAO(Connection conn) {
        this.conn = conn;
    }

    // queries 

    // Every unit plus its model name. 
    public List<String[]> listUnits() throws SQLException {
        String sql = "SELECT u.UnitID, p.ModelName, u.CurrentStationName, u.OverallStatus "
                   + "FROM Units u INNER JOIN Products p ON p.ProductID = u.ProductID "
                   + "ORDER BY u.UnitID";
        try (Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(sql)) {
            return toRows(rs);
        }
    }

    //Units with one status, like 'Rework'
    public List<String[]> unitsByStatus(String status) throws SQLException {
        String sql = "SELECT UnitID, CurrentStationName, OverallStatus FROM Units "
                   + "WHERE OverallStatus = ? ORDER BY UnitID";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, status);
            try (ResultSet rs = ps.executeQuery()) {
                return toRows(rs);
            }
        }
    }

    // All the station visits for one unit, oldest first. 
    public List<String[]> unitHistory(String unitId) throws SQLException {
        String sql = "SELECT l.LogID, w.StationName, o.FirstName, o.LastName, "
                   + "       l.CheckInTime, l.Minutes, l.TransitionStatus "
                   + "FROM StationTrackingLogs l "
                   + "INNER JOIN Workstations w ON w.StationID = l.StationID "
                   + "INNER JOIN Operators o    ON o.OperatorID = l.OperatorID "
                   + "WHERE l.UnitID = ? ORDER BY l.CheckInTime";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, unitId);
            try (ResultSet rs = ps.executeQuery()) {
                return toRows(rs);
            }
        }
    }

    // Avg/min/max minutes per station. Uses the StationTimeStats view. 
    public List<String[]> stationTimes() throws SQLException {
        String sql = "SELECT StationName, Visits, AvgMinutes, MinMinutes, MaxMinutes "
                   + "FROM StationTimeStats ORDER BY StationID";
        try (Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(sql)) {
            return toRows(rs);
        }
    }

    //  Defects that aren't fixed yet, and which unit/station they came from.
    public List<String[]> openDefects() throws SQLException {
        String sql = "SELECT d.DefectID, l.UnitID, w.StationName, d.DefectType "
                   + "FROM Defects d "
                   + "INNER JOIN StationTrackingLogs l ON l.LogID = d.LogID "
                   + "INNER JOIN Workstations w        ON w.StationID = l.StationID "
                   + "WHERE d.IsResolved = FALSE ORDER BY d.DefectID";
        try (Statement stmt = conn.createStatement();
             ResultSet rs = stmt.executeQuery(sql)) {
            return toRows(rs);
        }
    }

    // insert / update / delete 

    // Adds a new unit. New units always start at Assembly. 
    public int addUnit(String unitId, int productId) throws SQLException {
        String sql = "INSERT INTO Units (UnitID, ProductID, CurrentStationName, OverallStatus) "
                   + "VALUES (?, ?, 'Assembly', 'In Progress')";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, unitId);
            ps.setInt(2, productId);
            return ps.executeUpdate();
        }
    }

    //Sets a unit's current station and status. No log row, a visit is only logged at check-in. 
    public int updateUnit(String unitId, String stationName, String status) throws SQLException {
        String sql = "UPDATE Units SET CurrentStationName = ?, OverallStatus = ? WHERE UnitID = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, stationName);
            ps.setString(2, status);
            ps.setString(3, unitId);
            return ps.executeUpdate();
        }
    }

    // Deletes a unit. Its logs and defects are deleted too because of ON DELETE CASCADE. 
    public int deleteUnit(String unitId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("DELETE FROM Units WHERE UnitID = ?")) {
            ps.setString(1, unitId);
            return ps.executeUpdate();
        }
    }

    // helper 

    //Turns a ResultSet into rows of strings. Column names come from the metadata. 
    private List<String[]> toRows(ResultSet rs) throws SQLException {
        List<String[]> rows = new ArrayList<>();
        ResultSetMetaData md = rs.getMetaData();
        int cols = md.getColumnCount();
        String[] header = new String[cols];
        for (int i = 0; i < cols; i++) {
            header[i] = md.getColumnLabel(i + 1);
        }
        rows.add(header);
        while (rs.next()) {
            String[] row = new String[cols];
            for (int i = 0; i < cols; i++) {
                String value = rs.getString(i + 1);
                row[i] = (value == null) ? "-" : value;   // print NULLs as -
            }
            rows.add(row);
        }
        return rows;
    }
}
