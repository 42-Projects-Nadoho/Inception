#!/bin/sh
set -e

# Create the directory for WordPress installation
mkdir -p /var/www/html
cd /var/www/html

# Check if WordPress is already installed
if [ ! -f "wp-config.php" ]; then
    echo "[INFO] WordPress not found. Downloading and installing..."
    rm -rf *

    # Download and extract WordPress
    php -d memory_limit=512M /usr/local/bin/wp core download --locale=fr_FR --path=/var/www/html --allow-root

    echo "[INFO] WordPress downloaded. Creating wp-config.php..."
    DB_PASSWORD_VAL=$(cat /run/secrets/db_password)
    php -d memory_limit=512M /usr/local/bin/wp config create \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${DB_PASSWORD_VAL}" \
        --dbhost="mariadb" \
        --path=/var/www/html \
        --allow-root

    echo "[INFO] Installing WordPress..."
    WP_ADMIN_PASSWORD_VAL=$(cat /run/secrets/wp_admin_password)
    WP_USER_PASSWORD_VAL=$(cat /run/secrets/wp_user_password)

    php -d memory_limit=512M /usr/local/bin/wp core install \
        --url="${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD_VAL}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --path=/var/www/html \
        --allow-root

    echo "[INFO] Creating WordPress standard user..."
    php -d memory_limit=512M /usr/local/bin/wp user create \
        "${WP_USER}" \
        "${WP_USER_EMAIL}" \
        --user_pass="${WP_USER_PASSWORD_VAL}" \
        --role=author \
        --path=/var/www/html \
        --allow-root \
        || true

    echo "[INFO] WordPress installation completed successfully."
else
    echo "[INFO] WordPress is already installed. Skipping installation."
fi

exec /usr/sbin/php-fpm84 -F
