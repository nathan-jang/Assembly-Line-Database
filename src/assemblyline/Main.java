package assemblyline;

import java.sql.Connection;
import java.sql.SQLException;
import java.util.List;
import java.util.Scanner;

// The console menu. Reads what the user picks, calls UnitDAO and prints whatever comes back. No SQL in here, that's all in UnitDAO.

public class Main {

    private static final Scanner in = new Scanner(System.in);

    public static void main(String[] args) {
        // connect once when the program starts. if it fails just print why and quit
        try (Connection conn = DatabaseConnection.connect()) {
            System.out.println("Connected to the Assembly Line database.");
            UnitDAO dao = new UnitDAO(conn);
            runMenu(dao);
        } catch (SQLException e) {
            System.out.println("Could not connect to the database: " + e.getMessage());
            System.out.println("Check that PostgreSQL is running and config/db.properties is correct.");
        }
        System.out.println("Goodbye.");
    }

    private static void runMenu(UnitDAO dao) {
        while (true) {
            System.out.println();
            System.out.println("1) List all units            5) Add a unit");
            System.out.println("2) Units with a status       6) Update a unit");
            System.out.println("3) Station history of a unit 7) Delete a unit");
            System.out.println("4) Average time per station  8) Open defects");
            System.out.println("0) Exit");
            String choice = ask("Choose: ");
            if (choice == null || choice.equals("0")) {
                return;   // 0, or input ran out (happens when we pipe in the test file)
            }
            // if a query fails we print the error and go back to the menu
            try {
                switch (choice) {
                    case "1" -> print(dao.listUnits());
                    case "2" -> print(dao.unitsByStatus(ask("Status (In Progress / Rework / Completed): ")));
                    case "3" -> print(dao.unitHistory(ask("Unit ID: ")));
                    case "4" -> print(dao.stationTimes());
                    case "5" -> {
                        String id = ask("New unit ID (e.g. U-021): ");
                        if (id == null || id.isEmpty()) {
                            System.out.println("Unit ID can't be empty.");
                        } else {
                            int product = Integer.parseInt(ask("Product ID (1-15): "));
                            System.out.println(dao.addUnit(id, product) + " unit added at Assembly.");
                        }
                    }
                    case "6" -> {
                        String id = ask("Unit ID: ");
                        String station = ask("New station name (e.g. Wiring): ");
                        String status = ask("New status (In Progress / Rework / Completed): ");
                        int n = dao.updateUnit(id, station, status);
                        System.out.println(n == 1 ? "Unit updated." : "No unit with ID " + id + ".");
                    }
                    case "7" -> {
                        String id = ask("Unit ID to delete: ");
                        int n = dao.deleteUnit(id);
                        System.out.println(n == 1 ? "Unit deleted." : "No unit with ID " + id + ".");
                    }
                    case "8" -> print(dao.openDefects());
                    default -> System.out.println("Unknown option.");
                }
            } catch (NumberFormatException e) {
                System.out.println("Please enter a number.");
            } catch (SQLException e) {
                System.out.println("Error: " + explain(e));
            }
        }
    }

    // Gives a friendlier message for the errors we expect to see (by SQLState code). */
    private static String explain(SQLException e) {
        String state = e.getSQLState() == null ? "" : e.getSQLState();
        return switch (state) {
            case "23505" -> "that ID already exists.";
            case "23503" -> "that product or station does not exist.";
            case "23514" -> "that value is not allowed (check the status spelling).";
            default -> e.getMessage();
        };
    }

    // Prints the prompt and reads a line. Returns null if there's no more input. */
    private static String ask(String prompt) {
        System.out.print(prompt);
        return in.hasNextLine() ? in.nextLine().trim() : null;
    }

    // Prints the rows as a basic table. First row is the column names. */
    private static void print(List<String[]> rows) {
        for (String[] row : rows) {
            StringBuilder line = new StringBuilder();
            for (String value : row) {
                line.append(String.format("%-20s", value));
            }
            System.out.println(line.toString().stripTrailing());
        }
        System.out.println("(" + (rows.size() - 1) + " rows)");
    }
}
