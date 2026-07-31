FROM alpine:3.23

# Installing MariaDB package and its dependencies
RUN apk update && apk upgrade && apk add --no-cache mariadb mariadb-client

# Copying the custom MariaDB configuration file into the container 
COPY ./conf/my.cnf /etc/my.cnf.d/my.cnf

# EXPOSING the default MariaDB port
EXPOSE 3306

# Ecreating  vitals files for MariaDB and setting the correct permissions
RUN mkdir -p /var/lib/mysql /run/mysqld && \
    chown -R mysql:mysql /var/lib/mysql /run/mysqld

# Copying the initialization script into the container and setting the correct permissions
COPY ./tools/init_db.sh /usr/local/bin/init_db.sh
RUN chmod +x /usr/local/bin/init_db.sh

# RULE PID 1:
ENTRYPOINT ["init_db.sh"]
CMD ["mariadbd", "--user=mysql", "--console"]