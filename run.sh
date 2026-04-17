#!/usr/bin/env bash
set -e
if [ ! -f "./mvnw" ]; then
  echo "Maven Wrapper missing: add mvnw from the repository."
  exit 1
fi
chmod +x ./mvnw
xdg-open "http://localhost:8081/swagger-ui/index.html" >/dev/null 2>&1 || true
./mvnw -q package -DskipTests
exec java -jar target/java-testing-platform-1.0.0.jar
