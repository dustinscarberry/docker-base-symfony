ARG PHP_VERSION=latest

FROM $PHP_VERSION

# add s6 services
COPY services.d /etc/services.d
RUN chmod -R +x /etc/services.d

# override service startup timeout
ENV S6_CMD_WAIT_FOR_SERVICES_MAXTIME=0

# add s6 overlay
ADD https://github.com/just-containers/s6-overlay/releases/download/v3.2.3.2/s6-overlay-noarch.tar.xz /tmp
RUN tar -C / -Jxpf /tmp/s6-overlay-noarch.tar.xz
ADD https://github.com/just-containers/s6-overlay/releases/download/v3.2.3.2/s6-overlay-x86_64.tar.xz /tmp
RUN tar -C / -Jxpf /tmp/s6-overlay-x86_64.tar.xz

# copy symfony migration scripts
COPY migrations.sh /etc/cont-init.d/migrations.sh
RUN chmod -R +x /etc/cont-init.d/migrations.sh

# add composer installer
COPY --from=composer /usr/bin/composer /usr/bin/composer

# install included php extensions
RUN apk add --no-cache --virtual .build-deps zlib-dev libpng-dev libwebp-dev libjpeg-turbo-dev freetype-dev gmp-dev icu-dev libzip-dev libxml2-dev openldap-dev \
  && apk add --no-cache zlib libpng libwebp libjpeg freetype gmp icu libzip libxml2 libldap \
  && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
  && docker-php-ext-install gd mysqli pdo_mysql gmp intl zip exif soap ldap \
  && if ! php -m | grep -qi opcache; then \
    docker-php-ext-install opcache; \
  fi \
  && apk del .build-deps

# install external php extensions
ENV ORACLE_HOME=/opt/oracle/instantclient
ENV LD_LIBRARY_PATH=/opt/oracle/instantclient
RUN --mount=type=bind,from=ghcr.io/php/pie:bin,source=/pie,target=/usr/local/bin/pie \
  apk add --no-cache --virtual .build-deps $PHPIZE_DEPS imagemagick-dev unixodbc-dev libaio-dev \
  && apk add --no-cache libaio gcompat \
  && curl -fSLO "https://download.oracle.com/otn_software/linux/instantclient/2326400/instantclient-basiclite-linux.x64-23.26.4.0.0.zip" \
  && curl -fSLO "https://download.oracle.com/otn_software/linux/instantclient/2326400/instantclient-sdk-linux.x64-23.26.4.0.0.zip" \
  && unzip -o instantclient-basiclite-linux.x64-23.26.4.0.0.zip \
  && unzip -o instantclient-sdk-linux.x64-23.26.4.0.0.zip \
  && mkdir -p /opt/oracle \
  && mv instantclient_23_26 /opt/oracle/instantclient \
  && rm -f instantclient-*.zip \
  && ln -sf /opt/oracle/instantclient/libclntsh.so.12.1 /opt/oracle/instantclient/libclntsh.so \
  && ln -sf /opt/oracle/instantclient/libocci.so.12.1 /opt/oracle/instantclient/libocci.so \
  && mkdir -p /etc/ld.so.conf.d && echo /opt/oracle/instantclient | tee /etc/ld.so.conf.d/oracle-instantclient.conf \
  && ldconfig \
  && pie install oci8/oci8 --with-oci8=instantclient,/opt/oracle/instantclient \
  && pie install phpredis/phpredis \
  && apk add --no-cache imagemagick \
  && pie install imagick/imagick \
  && curl -fSLO "https://download.microsoft.com/download/5b705670-6f53-4df8-a084-d6c6098d95d7/msodbcsql18_18.7.2.1-1_amd64.apk" \
  && apk add --no-cache --allow-untrusted msodbcsql18_18.7.2.1-1_amd64.apk \
  && rm -rf msodbcsql18_18.7.2.1-1_amd64.apk \
  && pie install microsoft/sqlsrv:5.13.3 \
  && pie install microsoft/pdo_sqlsrv:5.13.3 \
  && apk del .build-deps

# copy php.ini
COPY php.ini "$PHP_INI_DIR/php.ini"

# change php-fpm to socket
RUN rm /usr/local/etc/php-fpm.d/*
COPY www.conf /usr/local/etc/php-fpm.d/www.conf

# adjust other php-fpm settings
COPY php-fpm.conf /usr/local/etc/php-fpm.conf

# install nginx
RUN apk add --no-cache nginx

# copy app nginx config
COPY nginx/app.conf /etc/nginx/sites-enabled/default
COPY nginx/nginx.conf /etc/nginx/nginx.conf
COPY nginx/inc /etc/nginx/inc

# setup ldap and fix self signed certificates
RUN apk add --no-cache openldap
RUN echo "TLS_REQCERT never" >> /etc/openldap/ldap.conf

# fix nginx permissions
RUN chown -R www-data:www-data /var/lib/nginx

EXPOSE 80

ENTRYPOINT ["/init"]