#!/usr/bin/env bash
set -e

echo "=== [2/4] Instalando y configurando WordPress con WP-CLI ==="

# Descargar e instalar WP-CLI
curl -sO https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
chmod +x wp-cli.phar
mv wp-cli.phar /usr/local/bin/wp

# Crear directorio web y descargar WordPress
mkdir -p /var/www/wordpress
cd /var/www/wordpress

wp core download --allow-root

# Crear wp-config.php
wp config create \
  --dbname="${DB_NAME}" \
  --dbuser="${DB_USER}" \
  --dbpass="${DB_PASS}" \
  --dbhost="127.0.0.1" \
  --allow-root

# Instalar WordPress (inicialmente en HTTP para luego migrarlo en https.sh)
wp core install \
  --url="http://localhost:8080" \
  --title="${WP_TITLE}" \
  --admin_user="${WP_ADMIN_USER}" \
  --admin_password="${WP_ADMIN_PASS}" \
  --admin_email="${WP_ADMIN_EMAIL}" \
  --skip-email \
  --allow-root

# Instalar y activar idioma español, zona horaria y enlaces permanentes
wp language core install es_ES --allow-root
wp site switch-language es_ES --allow-root
wp option update timezone_string "Europe/Madrid" --allow-root
wp rewrite structure '/%postname%/' --hard --allow-root

# Instalar y activar un tema distinto al de por defecto (ej. Astra)
wp theme install astra --activate --allow-root

# Instalar y activar al menos 2 plugins (Limit Login Attempts Reloaded + WPS Hide Login)
wp plugin install limit-login-attempts-reloaded wps-hide-login --activate --allow-root

# Crear los 3 usuarios adicionales (editor, autor y colaborador)
wp user create "${WP_EDITOR_USER}" "${WP_EDITOR_EMAIL}" --role=editor --user_pass="${WP_EDITOR_PASS}" --allow-root
wp user create "${WP_AUTHOR_USER}" "${WP_AUTHOR_EMAIL}" --role=author --user_pass="${WP_AUTHOR_PASS}" --allow-root
wp user create "${WP_CONTRIB_USER}" "${WP_CONTRIB_EMAIL}" --role=contributor --user_pass="${WP_CONTRIB_PASS}" --allow-root

# Crear 1 página y 2 entradas desde el script
wp post create --post_type=page --post_title="Sobre el Proyecto" --post_content="Página creada automáticamente con WP-CLI." --post_status=publish --allow-root
wp post create --post_type=post --post_title="Primera entrada automatizada" --post_content="Despliegue LEMP completado con Vagrant." --post_status=publish --allow-root
wp post create --post_type=post --post_title="Segunda entrada de prueba" --post_content="Configuración de seguridad y HTTPS lista." --post_status=publish --allow-root

# Aplicar propietario y permisos estrictos (Carpetas 755, Ficheros 644, wp-config.php 640)
chown -R www-data:www-data /var/www/wordpress
find /var/www/wordpress -type d -exec chmod 755 {} \;
find /var/www/wordpress -type f -exec chmod 644 {} \;
chmod 640 /var/www/wordpress/wp-config.php
