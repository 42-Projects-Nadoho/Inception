FROM alpine:3.23

#Installing PHP and dependencies for WordPress
RUN apk update && apk upgrade && apk add --no-cache \
    php \
    php-fpm \
    php-mysqli \
    php-session \
    php-json \
    php-curl \
    php-iconv \
    php-gd \
    php-xml \
    php-common \
    php-pdo \
    php-pdo_mysql \
    php-ctype \
    php-dom \
    php-phar \
    curl \
    wget

# Downloading WP-CLI to automate WordPress installation and configuration
RUN curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && \
    chmod +x wp-cli.phar && \
    mv wp-cli.phar /usr/local/bin/wp

# Configuration of PHP-FPM to listen on port 9000 instead of a linux socket
RUN sed -i "s|listen = 127.0.0.1:9000|listen = 9000|g" /etc/php*/php-fpm.d/www.conf

WORKDIR /var/www/html

EXPOSE 9000

# Copying the installation script
COPY ./tools/make_wordpress.sh /usr/local/bin/make_wordpress.sh
RUN chmod +x /usr/local/bin/make_wordpress.sh

ENTRYPOINT ["sh", "/usr/local/bin/make_wordpress.sh"]