#!/bin/sh
# Resets the database, replays tests/test_session_input.txt through the app and
# compares what it prints with tests/test_session_output.txt.
# WARNING: this deletes and reloads all data in the database from config/db.properties.
# Usage (from the project root):  sh tests/run_tests.sh
# If the output changed on purpose: cp out/test_session_output.txt tests/
cd "$(dirname "$0")/.." || exit 1
psql -q -d assembly_line -f db/drop_schema.sql 2>/dev/null   # errors here just mean the tables did not exist yet
psql -q -d assembly_line -v ON_ERROR_STOP=1 -f db/create_schema.sql && psql -q -d assembly_line -v ON_ERROR_STOP=1 -f db/initialize_data.sql || exit 1
mkdir -p out && javac -d out -cp "lib/*" src/assemblyline/*.java || exit 1
java -cp "out:lib/*" assemblyline.Main < tests/test_session_input.txt > out/test_session_output.txt
diff tests/test_session_output.txt out/test_session_output.txt && echo "PASS" || { echo "FAIL: output changed (see diff above)"; exit 1; }
