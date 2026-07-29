#!/bin/sh

if [ ! -d "/var/lib/mysql/mysql" ]; then
    echo "Initializing MariaDB database..."
    mysql_install_db --user=mysql --datadir=/var/lib/mysql

    mariadb --user=mysql --skip-networking &
    until mysqladmin ping &>/dev/null; do
        sleep 1
    done

    echo "Creating database and user..."
    mysqladmin shutdown
fi

exec mariadbd-safe --user=mysql