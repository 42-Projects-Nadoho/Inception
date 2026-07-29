FROM alpine:3.23

# Installing MariaDB package and its dependencies
RUN apk update && apk upgrade && apk add --no-cache mariadb mariadb-client

# Copying the custom MariaDB configuration file into the container 
COPY ./conf/my.cnf /etc/my.cnf.d/my.cnf
