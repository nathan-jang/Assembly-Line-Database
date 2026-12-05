#!/bin/sh
# Compiles and runs the app on macOS / Linux.  Usage:  ./run.sh
# Run from the project root so config/db.properties can be found.
cd "$(dirname "$0")" || exit 1
mkdir -p out
javac -d out -cp "lib/*" src/assemblyline/*.java || exit 1
java -cp "out:lib/*" assemblyline.Main
