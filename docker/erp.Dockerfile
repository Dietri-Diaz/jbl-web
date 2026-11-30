# Imagen del ERP de JBL (Laravel 12) servido con Apache.
#
# Se construye desde la raíz del repositorio (ver docker-compose.yml), porque
# además del código de erp/ necesita las fotos de assets/img/productos: el
# sembrador del catálogo las copia a public/uploads.

# ---- Etapa 1: dependencias de PHP con Composer ----
FROM composer:2 AS dependencias
WORKDIR /app
COPY erp/composer.json erp/composer.lock ./
# Sin paquetes de desarrollo y sin scripts: el código todavía no está copiado.
RUN composer install --no-dev --no-interaction --prefer-dist --no-progress --no-scripts

# ---- Etapa 2: imagen final ----
FROM php:8.2-apache

# Extensión para hablar con MariaDB y módulo de Apache para las rutas de Laravel.
RUN docker-php-ext-install pdo_mysql \
    && a2enmod rewrite

# Apache debe servir la carpeta public/, no la raíz del proyecto.
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri 's!AllowOverride None!AllowOverride All!g' /etc/apache2/apache2.conf

WORKDIR /var/www/html

# Código del ERP, dependencias de la etapa 1 y fotos del catálogo.
COPY erp/ ./
COPY --from=dependencias /app/vendor ./vendor
COPY assets/img/productos /var/www/assets/img/productos

# Script de arranque (se le quitan los saltos de línea de Windows por si acaso).
COPY docker/erp-arranque.sh /usr/local/bin/erp-arranque
RUN sed -i 's/\r$//' /usr/local/bin/erp-arranque \
    && chmod +x /usr/local/bin/erp-arranque \
    && cp .env.example .env \
    && php artisan package:discover --ansi \
    && mkdir -p public/uploads \
    && chown -R www-data:www-data storage bootstrap/cache public/uploads

EXPOSE 80
ENTRYPOINT ["erp-arranque"]
CMD ["apache2-foreground"]
