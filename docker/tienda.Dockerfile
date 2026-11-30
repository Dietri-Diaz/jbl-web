# Imagen de la tienda: páginas estáticas servidas con Nginx.
# Solo copia lo mismo que se publica en Vercel.
FROM nginx:alpine

COPY *.html /usr/share/nginx/html/
COPY css    /usr/share/nginx/html/css
COPY js     /usr/share/nginx/html/js
COPY assets /usr/share/nginx/html/assets
COPY data   /usr/share/nginx/html/data
COPY docs/creditos-imagenes.md /usr/share/nginx/html/docs/creditos-imagenes.md

EXPOSE 80
