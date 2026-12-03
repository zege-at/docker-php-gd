FROM php:8.6-fpm-alpine

# 1. Laufzeit-Abhängigkeiten installieren
RUN apk add --no-cache \
    imagemagick \
    graphicsmagick \
    ghostscript \
    libpng \
    libjpeg-turbo \
    libwebp \
    freetype \
    libzip \
    icu-libs \
    libpq

# 2. Build-Abhängigkeiten temporär installieren & Standard-Extensions bauen
RUN apk add --no-cache --virtual .build-deps \
        $PHPIZE_DEPS \
        postgresql-dev \
        icu-dev \
        libzip-dev \
        libpng-dev \
        libjpeg-turbo-dev \
        libwebp-dev \
        freetype-dev \
        pkgconf \
    && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j"$(nproc)" \
        pdo_pgsql \
        intl \
        gd \
        zip \
        opcache \
        bcmath \
    && apk del .build-deps

# 3. Imagick separat bauen (falls für PHP 8.6 kompatibel)
RUN apk add --no-cache --virtual .imagick-deps \
        $PHPIZE_DEPS \
        imagemagick-dev \
        git \
        pkgconf \
    && git clone --depth 1 https://github.com/Imagick/imagick.git /tmp/imagick \
    && cd /tmp/imagick \
    && phpize \
    && ./configure \
    && make -j"$(nproc)" \
    && make install \
    && docker-php-ext-enable imagick \
    && cd / \
    && rm -rf /tmp/imagick \
    && apk del .imagick-deps

# ImageMagick Policy anpassen (für PDF Verarbeitung)
RUN sed -i 's/rights="none" pattern="PDF"/rights="read|write" pattern="PDF"/' /etc/ImageMagick-7/policy.xml

WORKDIR /var/www/html
