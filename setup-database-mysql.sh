#!/bin/bash

# Required env:
#   MYSQL_ROOT_PASSWORD (and optionally MYSQL_ROOT_USER, MYSQL_HOST, MYSQL_PORT)
#
# Create DB/user or reset user's password with --force
# ./.coolify/setup-database-mysql.sh <database_name> <username> [--force]

# === Usage check ===
if [ $# -lt 2 ]; then
  echo "Usage: $0 <database_name> <username> [--force]"
  exit 1
fi

DB_NAME=$1
DB_USER=$2
FORCE=$3

# === Root connection details (env-overridable) ===
MYSQL_ROOT_USER=${MYSQL_ROOT_USER:-root}
MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD:-}
MYSQL_HOST=${MYSQL_HOST:-localhost}
MYSQL_PORT=${MYSQL_PORT:-3306}

if [ -z "$MYSQL_ROOT_PASSWORD" ]; then
  echo "Error: MYSQL_ROOT_PASSWORD environment variable is required."
  exit 1
fi

# === Generate Strong Random Password ===
DB_PASS=$(head /dev/urandom | tr -dc A-Za-z0-9 | head -c 20)

# === Helper to execute SQL ===
mysql_exec() {
  mysql -u "$MYSQL_ROOT_USER" -p"$MYSQL_ROOT_PASSWORD" -h "$MYSQL_HOST" -P "$MYSQL_PORT" -N -s -e "$1"
}

# === Function: check if database exists ===
db_exists=$(mysql -u "$MYSQL_ROOT_USER" -p"$MYSQL_ROOT_PASSWORD" -h "$MYSQL_HOST" -P "$MYSQL_PORT" -N -s -e "SELECT 1 FROM INFORMATION_SCHEMA.SCHEMATA WHERE SCHEMA_NAME='$DB_NAME' LIMIT 1;")

# === Function: check if user exists (any host) ===
user_count=$(mysql -u "$MYSQL_ROOT_USER" -p"$MYSQL_ROOT_PASSWORD" -h "$MYSQL_HOST" -P "$MYSQL_PORT" -N -s -e "SELECT COUNT(*) FROM mysql.user WHERE user='$DB_USER';")

# === Database creation logic ===
if [ "$db_exists" = "1" ]; then
  echo "Database '$DB_NAME' already exists. Skipping creation."
else
  echo "Creating database '$DB_NAME'..."
  mysql_exec "CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;"
fi

# === User creation logic ===
if [ "${user_count:-0}" -gt 0 ]; then
  if [ "$FORCE" = "--force" ]; then
    echo "User '$DB_USER' already exists. Forcing password reset..."
    mysql_exec "ALTER USER '$DB_USER'@'%' IDENTIFIED BY '$DB_PASS';"
    mysql_exec "ALTER USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
  else
    echo "User '$DB_USER' already exists. Skipping creation."
    # Fetching existing password is not possible; only reset if --force is used
    DB_PASS="(unchanged)"
  fi
else
  echo "Creating user '$DB_USER'..."
  mysql_exec "CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_PASS';"
  mysql_exec "CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';"
fi

# === Grant privileges (safe to re-run, idempotent) ===
mysql_exec "GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'%';"
mysql_exec "GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'localhost';"
mysql_exec "FLUSH PRIVILEGES;"

# === Output the credentials ===
echo "=================================="
echo " Database setup complete!"
echo "----------------------------------"
echo " DB_HOST=${MYSQL_HOST:-$HOSTNAME}"
echo " DB_PORT=${MYSQL_PORT:-3306}"
echo " DB_NAME=$DB_NAME"
echo " DB_USER=$DB_USER"
echo " DB_PASSWORD=$DB_PASS"
echo "=================================="


