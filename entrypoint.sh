#!/bin/sh
# Combined container entrypoint: starts MySQL (using the official mysql:8.4
# entrypoint for first-boot initialization) and then the Spring Boot backend.
#
# Required MySQL env vars (same names the official image uses):
#   MYSQL_DATABASE, MYSQL_USER, MYSQL_PASSWORD, MYSQL_ROOT_PASSWORD
set -eu

MYSQL_USER="${MYSQL_USER:-stockintel}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-stockintel}"
MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-stockintelroot}"

# The official entrypoint initializes an empty data dir, creates the database
# and app user, and is a no-op on subsequent boots. It ends by exec'ing mysqld.
/usr/local/bin/docker-entrypoint.sh mysqld &
MYSQL_PID=$!

shutdown_mysql() {
  if kill -0 "$MYSQL_PID" 2>/dev/null; then
    MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysqladmin --protocol=tcp -h 127.0.0.1 -u root shutdown >/dev/null 2>&1 \
      || kill -TERM "$MYSQL_PID" 2>/dev/null \
      || true
    wait "$MYSQL_PID" 2>/dev/null || true
  fi
}

# Wait for the real server on TCP 3306. (The official entrypoint briefly runs a
# socket-only temporary server during first-boot setup, which we must not use.)
attempt=0
until MYSQL_PWD="$MYSQL_PASSWORD" mysqladmin --protocol=tcp -h 127.0.0.1 -u "$MYSQL_USER" ping --silent >/dev/null 2>&1; do
  if ! kill -0 "$MYSQL_PID" 2>/dev/null; then
    echo "MySQL exited during startup" >&2
    wait "$MYSQL_PID"
    exit 1
  fi
  attempt=$((attempt + 1))
  if [ "$attempt" -ge 120 ]; then
    echo "MySQL did not become ready within 120s" >&2
    shutdown_mysql
    exit 1
  fi
  sleep 1
done
echo "MySQL is ready on 127.0.0.1:3306"

# Run the backend in the background so this shell can forward stop signals.
java -jar /app/app.jar &
APP_PID=$!
trap 'kill -TERM "$APP_PID" 2>/dev/null || true' TERM INT

set +e
wait "$APP_PID"
APP_STATUS=$?
set -e

# Backend stopped (crash or signal): shut MySQL down cleanly before exiting.
shutdown_mysql
exit "$APP_STATUS"
