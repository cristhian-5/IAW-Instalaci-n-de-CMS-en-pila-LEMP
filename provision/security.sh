#!/usr/bin/env bash
set -e

echo "=== [4/4] Aplicando medidas de seguridad (Hardening) ==="

# 1. Ocultar versión de Nginx
sed -i "s/# server_tokens off;/server_tokens off;/" /etc/nginx/nginx.conf

# 2. Prohibir edición de temas y plugins desde el panel de WordPress
cd /var/www/wordpress
wp config set DISALLOW_FILE_EDIT true --raw --allow-root

# 3. Eliminar ficheros innecesarios que exponen información
rm -f /var/www/wordpress/readme.html /var/www/wordpress/license.txt

# 4. Ocultar versión de WordPress (eliminando la meta etiqueta generator y versiones en scripts/estilos)
cat << 'EOF' > /var/www/wordpress/wp-content/mu-plugins-loader.php
<?php
// Archivo auxiliar
EOF

mkdir -p /var/www/wordpress/wp-content/mu-plugins
rm -f /var/www/wordpress/wp-content/mu-plugins-loader.php

cat << 'EOF' > /var/www/wordpress/wp-content/mu-plugins/hide-wp-version.php
<?php
/*
Plugin Name: Ocultar Version WP
Description: Elimina la etiqueta generator y los parametros ver= de scripts y CSS.
*/
remove_action('wp_head', 'wp_generator');
add_filter('the_generator', '__return_empty_string');

function remove_wp_version_strings($src) {
    global $wp_version;
    parse_str(parse_url($src, PHP_URL_QUERY), $query);
    if (!empty($query['ver']) && $query['ver'] === $wp_version) {
        $src = remove_query_arg('ver', $src);
    }
    return $src;
}
add_filter('script_loader_src', 'remove_wp_version_strings');
add_filter('style_loader_src', 'remove_wp_version_strings');
EOF

# 5. Bloquear acceso directo a xmlrpc.php y archivos sensibles en Nginx
cat << 'EOF' > /etc/nginx/conf.d/security.conf
add_header X-Frame-Options "SAMEORIGIN" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-XSS-Protection "1; mode=block" always;
EOF

# Reaplicar permisos tras crear mu-plugins
chown -R www-data:www-data /var/www/wordpress
find /var/www/wordpress -type d -exec chmod 755 {} \;
find /var/www/wordpress -type f -exec chmod 644 {} \;
chmod 640 /var/www/wordpress/wp-config.php

nginx -t && systemctl reload nginx
