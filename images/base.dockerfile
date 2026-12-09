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
RUN apk add --no-cache --virtual .build-deps zlib-dev libpng-dev libwebp-dev libjpeg-turbo-dev freetype-dev gmp-dev icu-dev libzip-dev libxml2-dev \
  && apk add --no-cache zlib libpng libwebp libjpeg freetype gmp icu libzip libxml2 \
  && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
  && docker-php-ext-install gd mysqli pdo_mysql gmp intl zip exif soap \
  && if ! php -m | grep -qi opcache; then \
    docker-php-ext-install opcache; \
  fi \
  && apk del .build-deps

# install external php extensions
RUN --mount=type=bind,from=ghcr.io/php/pie:bin,source=/pie,target=/usr/local/bin/pie \
  apk add --no-cache --virtual .build-deps $PHPIZE_DEPS imagemagick-dev \
  && pie install phpredis/phpredis \
  && apk add --no-cache imagemagick \
  && pie install imagick/imagick \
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

# fix nginx permissions
RUN chown -R www-data:www-data /var/lib/nginx

EXPOSE 80

ENTRYPOINT ["/init"]