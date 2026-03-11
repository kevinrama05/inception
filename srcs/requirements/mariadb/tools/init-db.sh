#!/bin/bash
set -e

MARKER="/var/lib/mysql/.db_initialized"

if [ ! -f "$MARKER" ]; then
    echo "Running MariaDB first-time initialization..."

    chown -R mysql:mysql /var/lib/mysql
    mysql_install_db --user=mysql --datadir=/var/lib/mysql

    mariadbd --user=mysql --skip-networking &
    pid="$!"

    for i in {1..30}; do
        if mariadb -u root --socket=/run/mysqld/mysqld.sock -e "SELECT 1" >/dev/null 2>&1; then
            break
        fi
        echo "Waiting for MariaDB..."
        sleep 1
    done

    echo "Creating database and users..."
    mariadb -u root --socket=/run/mysqld/mysqld.sock <<EOF
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

    echo "Stopping temporary MariaDB..."
    kill "$pid"
    wait "$pid" || true
    touch "$MARKER"
fi

echo "Starting MariaDB normally..."
exec mariadbd --user=mysql
~                         
