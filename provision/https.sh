#!/usr/bin/env bash
set -e

echo "=== [3/4] Configurando HTTPS, SAN, HTTP/2 y redirección ==="
PHP_VER=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')

# Generar certificado autofirmado válido para localhost con SAN
mkdir -p /etc/nginx/ssl
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/wordpress.key \
  -out /etc/nginx/ssl/wordpress.crt \
  -subj "/C=ES/ST=Extremadura/L=Merida/O=ASIR/CN=localhost" \
  -addext "subjectAltName=DNS:localhost,IP:127.0.0.1"

# Configurar Nginx: bloque 80 redirige a https://localhost:8443 y bloque 443 sirve con HTTP/2
cat << EOF > /etc/nginx/sites-available/wordpress
server {
    listen 80;
    server_name localhost;
    return 301 https://localhost:8443\$request_uri;
}

server {
    listen 443 ssl http2;
    server_name localhost;

    ssl_certificate /etc/nginx/ssl/wordpress.crt;
    ssl_certificate_key /etc/nginx/ssl/wordpress.key;
    ssl_protocols TLSv1.2 TLSv1.3;

    root /var/www/wordpress;
    index index.php index.html;

    location / {
        try_files \$uri \$uri/ /index.php?\$args;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php${PHP_VER}-fpm.sock;
        fastcgi_param HTTPS on;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF

nginx -t && systemctl reload nginx

# Actualizar URLs en WordPress para evitar contenido mixto
cd /var/www/wordpress
wp option update home "${WP_URL}" --allow-root
wp option update siteurl "${WP_URL}" --allow-root
wp search-replace "http://localhost:8080" "${WP_URL}" --all-tables --allow-root
