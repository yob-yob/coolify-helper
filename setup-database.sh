#!/bin/bash

# === Usage check ===
if [ $# -lt 2 ]; then
  echo "Usage: $0 <database_name> <username> [--force]"
  exit 1
fi

DB_NAME=$1
DB_USER=$2
FORCE=$3

# === Generate Strong Random Password ===
DB_PASS=$(head /dev/urandom | tr -dc A-Za-z0-9 | head -c 20)

# === Function: check if database exists ===
db_exists=$(psql -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'" -U "$POSTGRES_USER")

# === Function: check if user exists ===
user_exists=$(psql -tAc "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'" -U "$POSTGRES_USER")

# === Database creation logic ===
if [ "$db_exists" = "1" ]; then
  echo "Database '$DB_NAME' already exists. Skipping creation."
else
  echo "Creating database '$DB_NAME'..."
  psql -U "$POSTGRES_USER" -c "CREATE DATABASE $DB_NAME;"
fi

# === User creation logic ===
if [ "$user_exists" = "1" ]; then
  if [ "$FORCE" = "--force" ]; then
    echo "User '$DB_USER' already exists. Forcing password reset..."
    psql -U "$POSTGRES_USER" -c "ALTER USER $DB_USER WITH PASSWORD '$DB_PASS';"
  else
    echo "User '$DB_USER' already exists. Skipping creation."
    # Fetch existing password is not possible (PG doesn't expose it),
    # so generate a new one only if --force is used
    DB_PASS="(unchanged)"
  fi
else
  echo "Creating user '$DB_USER'..."
  psql -U "$POSTGRES_USER" -c "CREATE USER $DB_USER WITH PASSWORD '$DB_PASS';"
fi

# === Grant privileges (safe to re-run, idempotent) ===
psql -U "$POSTGRES_USER" <<EOF
GRANT ALL PRIVILEGES ON DATABASE $DB_NAME TO $DB_USER;
\c $DB_NAME
GRANT ALL ON SCHEMA public TO $DB_USER;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO $DB_USER;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO $DB_USER;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON FUNCTIONS TO $DB_USER;
EOF

# === Output the credentials ===
echo "=================================="
echo " Database setup complete!"
echo "----------------------------------"
echo " DB_HOST=${HOSTNAME}"
echo " DB_PORT=5432"
echo " DB_NAME=$DB_NAME"
echo " DB_USER=$DB_USER"
echo " DB_PASSWORD=$DB_PASS"
echo "=================================="