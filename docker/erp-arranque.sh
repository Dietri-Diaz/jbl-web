#!/bin/sh
# Arranque del contenedor del ERP.
# 1) genera la clave de la aplicación si no llegó por variable de entorno,
# 2) espera a que MariaDB acepte conexiones (o prepara SQLite si DB_CONNECTION=sqlite),
# 3) crea las tablas y, solo la primera vez, carga los datos de demostración,
# 4) entrega el control a Apache.
set -e

if [ -z "$APP_KEY" ]; then
    php artisan key:generate --force --ansi
fi

if [ "$DB_CONNECTION" = "sqlite" ]; then
    # Modo de un solo contenedor (por ejemplo en Render): la base es un archivo
    # SQLite dentro del propio contenedor. Sirve para una demostración; los
    # datos se pierden cuando la plataforma reinicia el servicio.
    DB_DATABASE="${DB_DATABASE:-/var/www/html/database/database.sqlite}"
    export DB_DATABASE
    [ -f "$DB_DATABASE" ] || touch "$DB_DATABASE"
    php artisan migrate --force --ansi
    usuarios=$(php -r 'echo (new PDO("sqlite:".getenv("DB_DATABASE")))->query("select count(*) from users")->fetchColumn();')
    if [ "$usuarios" = "0" ]; then
        echo "Base vacia: se cargan los datos de demostracion."
        php artisan db:seed --force --ansi
    fi
    chown -R www-data:www-data database
else
    echo "Esperando a la base de datos en $DB_HOST:$DB_PORT..."
    intentos=0
    until php -r 'new PDO("mysql:host=".getenv("DB_HOST").";port=".getenv("DB_PORT").";dbname=".getenv("DB_DATABASE"), getenv("DB_USERNAME"), getenv("DB_PASSWORD"));' 2>/dev/null; do
        intentos=$((intentos + 1))
        if [ "$intentos" -ge 30 ]; then
            echo "La base de datos no respondió después de 60 segundos."
            exit 1
        fi
        sleep 2
    done

    php artisan migrate --force --ansi

    # La siembra solo corre con la base vacía: reiniciar el contenedor no borra datos.
    usuarios=$(php -r 'echo (new PDO("mysql:host=".getenv("DB_HOST").";port=".getenv("DB_PORT").";dbname=".getenv("DB_DATABASE"), getenv("DB_USERNAME"), getenv("DB_PASSWORD")))->query("select count(*) from users")->fetchColumn();')
    if [ "$usuarios" = "0" ]; then
        echo "Base vacía: se cargan los datos de demostración."
        php artisan db:seed --force --ansi
    fi
fi

chown -R www-data:www-data storage bootstrap/cache public/uploads

exec "$@"
