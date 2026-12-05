package assemblyline;

import java.io.FileInputStream;
import java.io.IOException;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.Properties;

// Opens the connection to the PostgreSQL database. The url, username and password come from config/db.properties so we
// don't have our passwords sitting in the code. The file looks like:
// db.url=jdbc:postgresql://localhost:5432/assembly_line
// db.user=postgres db.password=secret

public class DatabaseConnection {

    private static final String CONFIG_FILE = "config/db.properties";

    public static Connection connect() throws SQLException {
        // load the driver (the jar in lib/)
        try {
            Class.forName("org.postgresql.Driver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("PostgreSQL JDBC driver not found. Run the program with run.sh / run.bat.");
        }

        // read the settings file
        Properties config = new Properties();
        try (FileInputStream in = new FileInputStream(CONFIG_FILE)) {
            config.load(in);
        } catch (IOException e) {
            throw new SQLException("Could not read " + CONFIG_FILE
                    + ". Copy config/db.properties.example to config/db.properties and fill it in.");
        }

        // password can be left out (Postgres.app on mac doesn't need one)
        return DriverManager.getConnection(
                config.getProperty("db.url"),
                config.getProperty("db.user"),
                config.getProperty("db.password", ""));
    }
}
