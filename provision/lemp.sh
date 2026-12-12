#!/usr/bin/env bash
set -e

echo "=== [1/4] Instalando pila LEMP ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update -y

# Instalar Nginx, MariaDB, PHP-FPM y extensiones necesarias para WordPress
apt-get install -y nginx mariadb-server php-fpm php-mysql php-curl php-gd \
  php-mbstring php-xml php-xmlrpc php-soap php-intl php-zip curl unzip

# Detectar versión de PHP instalada
PHP_VER=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')

# Configurar subida de archivos a 64 MB en PHP
sed -i "s/^upload_max_filesize = .*/upload_max_filesize = 64M/" /etc/php/${PHP_VER}/fpm/php.ini
sed -i "s/^post_max_size = .*/post_max_size = 64M/" /etc/php/${PHP_VER}/fpm/php.ini
sed -i "s/^memory_limit = .*/memory_limit = 256M/" /etc/php/${PHP_VER}/fpm/php.ini

# Configurar subida de archivos a 64 MB en Nginx
cat << 'EOF' > /etc/nginx/conf.d/uploads.conf
client_max_body_size 64M;
EOF

# Asegurar que MariaDB solo escucha en localhost (127.0.0.1)
sed -i "s/^bind-address.*/bind-address = 127.0.0.1/" /etc/mysql/mariadb.conf.d/50-server.cnf

systemctl restart php${PHP_VER}-fpm
systemctl restart mariadb
systemctl enable nginx mariadb php${PHP_VER}-fpm

# Configurar Base de Datos y usuario exclusivo para WordPress
if mysql -u root -e "SELECT 1;" >/dev/null 2>&1; then
  MYSQL_CMD="mysql -u root"
else
  MYSQL_CMD="mysql -u root -p${DB_ROOT_PASS}"
fi

$MYSQL_CMD << EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASS}';
CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASS}';
GRANT ALL PRIVILEGES ON ${DB_NAME}.* TO '${DB_USER}'@'localhost';
FLUSH PRIVILEGES;
EOF

# Configurar VirtualHost HTTP inicial de Nginx
cat << EOF > /etc/nginx/sites-available/wordpress
server {
    listen 80;
    server_name localhost;
    root /var/www/wordpress;
    index index.php index.html;

    location / {
        try_files \$uri \$uri/ /index.php?\$args;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php${PHP_VER}-fpm.sock;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF

rm -f /etc/nginx/sites-enabled/default
ln -sf /etc/nginx/sites-available/wordpress /etc/nginx/sites-enabled/wordpress
nginx -t && systemctl reload nginx
