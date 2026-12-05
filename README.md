# Assembly Line Workstation & Unit Tracking Database

**Team:** Nathan Jang, Shoei Nakayama 

## What it is

A PostgreSQL database that keeps track of units as they go through the stations on an assembly line, plus a small Java console app that talks to it with JDBC. From the app you can list and search units, look at the station history of a unit, see the average time per station and the open defects, and add / update / delete units.

It's split into three tiers:


1. Presentation | `src/assemblyline/Main.java` | the menu, reads input and prints results |
2. Data access | `src/assemblyline/UnitDAO.java`, `DatabaseConnection.java` | all the SQL, run through JDBC |
3. Database | PostgreSQL (`db/*.sql`) | tables, keys, constraints, views |

## What you need

- PostgreSQL 14 or newer (we tested on 16), and it has to be running
- Java JDK 17+ (`javac -version` to check)
- The PostgreSQL JDBC driver, already in `lib/` (or get it from https://jdbc.postgresql.org/download/)

## Setup

**1. Make the database:** `createdb assembly_line`

**2. Create the tables and load the data** (run these from the project folder):

```sh
psql -d assembly_line -f db/drop_schema.sql      # skip this the first time, there's nothing to drop yet
psql -d assembly_line -f db/create_schema.sql
psql -d assembly_line -f db/initialize_data.sql
```

To reset the data later just run all three again in that order. 

**3. Set up the connection:** copy `config/db.properties.example` to `config/db.properties`
and change it to match your setup:

```properties
db.url=jdbc:postgresql://localhost:5432/assembly_line
db.user=postgres
db.password=1234
```
**4. Compile and run:**

```sh
./run.sh          # mac / linux  (if you get "permission denied": chmod +x run.sh)
run.bat           # windows
```

## Using the app

```
1) List all units            5) Add a unit
2) Units with a status       6) Update a unit
3) Station history of a unit 7) Delete a unit
4) Average time per station  8) Open defects
0) Exit
```

For example pick 3 and type `U-002` to see every station that unit went through. Pick 5 to
add `U-021` as product 2, then 6 to send it to `Wiring`, then 7 to delete it. Sending a
unit to a station doesn't add anything to its history yet, a visit only gets logged once
someone checks it in there.

## Sample queries

run `psql -d assembly_line -a -f db/sample_queries.sql` in terminal (make sure to run after you ran create__schema and intialize_data)

This will bring you to a pager result to scroll through but we found it kind of frustrating so run this to output it with no pager
`psql -d assembly_line -a -P pager=off -f db/sample_queries.sql`

## Tests

running `sh tests/run_tests.sh` in terminal resets the database, feeds `tests/test_session_input.txt` into the program, and compares what it prints with `tests/test_session_output.txt`. It prints PASS, or FAIL with the lines that changed. 

## If something goes wrong

| `Connection ... refused` | Postgres isn't running, or the port in `db.url` is wrong |
| `password authentication failed` | wrong `db.user` / `db.password` |
| `database "assembly_line" does not exist` | run `createdb assembly_line` |
| `relation "units" does not exist` | run `create_schema.sql` and `initialize_data.sql` |
| `relation "..." already exists` | run `drop_schema.sql` before `create_schema.sql` |
| `role "postgres" does not exist` (mac) | use your Mac username for `db.user` |
| `JDBC driver not found` | start the app with `run.sh` / `run.bat` |
| `javac: command not found` | install JDK 17+ (e.g. https://adoptium.net) |
