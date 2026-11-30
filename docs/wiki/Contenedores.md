# Contenedores (Docker)

El proyecto usa Docker en dos lugares:

| Dónde | Archivo | Para qué |
|-------|---------|----------|
| Sistema completo | `docker-compose.yml` + `docker/` | Levantar tienda, ERP y base de datos con un solo comando |
| Jenkins | `jenkins/docker-compose.yml` | Servidor de integración y entrega continua |

## Levantar el sistema completo

Requisito único: Docker Desktop encendido. No hace falta PHP, Composer ni MySQL en la PC.

```bash
git clone https://github.com/Dietri-Diaz/jbl-web.git
cd jbl-web
docker compose up -d --build
```

| Servicio | Contenedor | Imagen | Dirección |
|----------|------------|--------|-----------|
| Tienda | `jbl-tienda` | Nginx + páginas estáticas | http://localhost:5500 |
| ERP | `jbl-erp` | PHP 8.2 + Apache + Laravel 12 | http://localhost:8000 |
| Base de datos | `jbl-db` | MariaDB 10.11 | solo dentro de la red de Docker |

Cuenta de demostración del ERP: `admin@jbl.pe` / `admin123`.

## Qué pasa al arrancar

1. `jbl-db` arranca y Docker espera a que esté sana (`healthcheck`).
2. `jbl-erp` ejecuta `docker/erp-arranque.sh`: genera la clave, crea las tablas con las migraciones y, solo si la base está vacía, carga el catálogo y los datos de demostración.
3. `jbl-tienda` sirve las páginas; como se abre desde `localhost`, la tienda encuentra al ERP en el puerto 8000 y los pedidos se guardan en la base.

## Comandos útiles

```bash
docker compose ps              # estado de los tres contenedores
docker compose logs -f erp     # ver el arranque del ERP
docker compose exec erp php artisan tinker
docker compose down            # apagar (los datos se conservan)
docker compose down -v         # apagar y borrar los datos
```

## Datos que se conservan

| Volumen | Contenido |
|---------|-----------|
| `jbl_db` | Archivos de MariaDB: productos, pedidos, usuarios, bitácora |
| `jbl_fotos` | Fotos de productos subidas desde el panel |

## Portabilidad y escalabilidad

- **Portabilidad:** la misma imagen corre igual en Windows, Linux, macOS o un servidor en la nube; la versión de PHP y sus extensiones quedan fijadas en `docker/erp.Dockerfile`, no dependen de lo que tenga instalado cada integrante.
- **Escalabilidad:** el ERP no guarda estado dentro del contenedor (sesiones y caché van a la base; las fotos, a un volumen), así que se pueden levantar varias copias detrás de un balanceador. La base de datos se puede mover a un servicio administrado cambiando solo las variables `DB_*`.
- **Límite actual:** las claves del `docker-compose.yml` son de demostración; en un servidor real se pasan como secretos.
