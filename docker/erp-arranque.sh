#!/bin/sh
# Arranque del contenedor del ERP.
# 1) genera la clave de la aplicación si no llegó por variable de entorno,
# 2) espera a que MariaDB acepte conexiones,
# 3) crea las tablas y, solo la primera vez, carga los datos de demostración,
# 4) entrega el control a Apache.
set -e

if [ -z "$APP_KEY" ]; then
    php artisan key:generate --force --ansi
fi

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

chown -R www-data:www-data storage bootstrap/cache public/uploads

exec "$@"
