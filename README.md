# Instalación de CMS en pila LEMP

**Autor:** Cristhian Carvajal Barragán  
**Módulo:** ASIR  
**Enlace al Screencast:** [Ver vídeo de demostración aquí](AQUI_PEGA_EL_ENLACE_DE_TU_VIDEO_YOUTUBE_O_DRIVE)

---

## Índice
1. [Introducción e Infraestructura](#1-introducción-e-infraestructura)
2. [Gestión de Variables de Entorno](#2-gestión-de-variables-de-entorno)
3. [Explicación Paso a Paso del Aprovisionamiento](#3-explicación-paso-a-paso-del-aprovisionamiento)
   - [3.1. Orquestación con Vagrantfile](#31-orquestación-con-vagrantfile)
   - [3.2. Despliegue de la Pila LEMP (`provision/lemp.sh`)](#32-despliegue-de-la-pila-lemp-provisionlempsh)
   - [3.3. Instalación y Configuración de WordPress (`provision/wordpress.sh`)](#33-instalación-y-configuración-de-wordpress-provisionwordpresssh)
   - [3.4. Configuración de HTTPS y HTTP/2 (`provision/https.sh`)](#34-configuración-de-https-y-http2-provisionhttpssh)
   - [3.5. Refuerzo de Seguridad (`provision/security.sh`)](#35-refuerzo-de-seguridad-provisionsecuritysh)
4. [Informe de Auditoría de Seguridad con WPScan](#4-informe-de-auditoría-de-seguridad-con-wpscan)
5. [Problemas Encontrados y Cómo se Resolvieron](#5-problemas-encontrados-y-cómo-se-resolvieron)
6. [Bibliografía y Uso de Inteligencia Artificial](#6-bibliografía-y-uso-de-inteligencia-artificial)

---

## 1. Introducción e Infraestructura

En esta práctica he montado un despliegue completo y 100 % automatizado de **WordPress** sobre una pila **LEMP** (Linux, Nginx, MariaDB y PHP-FPM). La idea principal es no tener que configurar nada a mano dentro del servidor: con lanzar `vagrant up`, toda la infraestructura se instala, se configura con HTTPS y queda asegurada por sí sola.

### Infraestructura utilizada
* **Virtualización:** Oracle VirtualBox.
* **Automatización:** HashiCorp Vagrant.
* **Sistema operativo:** Debian 12 Bookworm (`debian/bookworm64`), en una máquina llamada `lemp-Cristhian` con 2 núcleos (vCPU) y 2048 MB de RAM.
* **Mapeo de puertos:**
  * Puerto `8080` de mi ordenador $\rightarrow$ Puerto `80` (HTTP) de la máquina virtual.
  * Puerto `8443` de mi ordenador $\rightarrow$ Puerto `443` (HTTPS) de la máquina virtual.

---

## 2. Gestión de Variables de Entorno

Para no subir contraseñas ni datos sensibles al repositorio público de GitHub, he guardado todas las variables (usuarios, claves de la base de datos, credenciales de WordPress y nombre de la máquina) dentro de un archivo `.env` en la raíz del proyecto.

Este fichero `.env` está bloqueado en el `.gitignore` para que Git lo ignore. En su lugar, he dejado un `.env.example` con datos de prueba para que cualquiera que clone el repositorio sepa qué estructura necesita para levantarlo.

---

## 3. Explicación Paso a Paso del Aprovisionamiento

### 3.1. Orquestación con Vagrantfile
El `Vagrantfile` es el archivo que dirige todo el proceso. Primero lee línea por línea el fichero `.env` para cargar las variables. Después, descarga la imagen base `debian/bookworm64`, le pone de hostname `lemp-Cristhian`, redirige los puertos (`8080:80` y `8443:443`) y va ejecutando en orden los cuatro scripts de la carpeta `provision/`, pasándoles las variables necesarias.

![Ejecución exitosa de vagrant up](capturas/1_vagrant_up.png)

Cuando termina de levantarse la máquina, compruebo desde fuera con `vagrant status` que está corriendo sin problemas. Luego entro por SSH para revisar el `hostname`, comprobar con `systemctl status` que `nginx`, `php8.2-fpm` y `mariadb` están activos, y verificar con `ss -tlnp` que Nginx escucha en los puertos `80` y `443` mientras que MariaDB solo acepta conexiones en local (`127.0.0.1:3306`).

![Estado de la máquina virtual con vagrant status](capturas/4_1_vagrant_status.png)

![Servicios activos y puertos en escucha](capturas/4_2_servicios_puertos.png)

---

### 3.2. Despliegue de la Pila LEMP (`provision/lemp.sh`)
Este primer script se encarga de dejar listo el entorno base del servidor:
1. Actualiza los repositorios de Debian 12 e instala de forma automática `nginx`, `mariadb-server`, `php-fpm` y todas las extensiones de PHP que pide WordPress (`php-mysql`, `php-curl`, `php-gd`, `php-mbstring`, `php-xml`, `php-xmlrpc`, `php-soap`, `php-intl` y `php-zip`).
2. Sube el límite de subida de archivos a `64M` modificando `upload_max_filesize` y `post_max_size` en el `php.ini` de PHP-FPM, y añadiendo `client_max_body_size 64M;` en Nginx.
3. Configura `bind-address = 127.0.0.1` en MariaDB para que nadie pueda conectarse a la base de datos desde fuera de la propia máquina.
4. Cambia la contraseña de `root` en MariaDB, crea la base de datos `wordpress` en `utf8mb4` y crea un usuario específico con permisos únicamente sobre esa base de datos.
5. Crea la configuración inicial de Nginx apuntando a `/var/www/wordpress` y deja habilitados todos los servicios para que arranquen solos.

---

### 3.3. Instalación y Configuración de WordPress (`provision/wordpress.sh`)
Con este script instalo y configuro WordPress entero desde la terminal usando **WP-CLI**, sin tener que pasar por el asistente web:
1. Descarga WP-CLI y lo deja listo para usar en `/usr/local/bin/wp`.
2. Descarga WordPress en `/var/www/wordpress`, genera el archivo `wp-config.php` conectado a MariaDB y lanza la instalación poniendo mi nombre en el título del sitio (*Portal Web de Cristhian*).
3. Instala y activa el paquete de idioma español (`es_ES`), cambia la zona horaria a `Europe/Madrid` y ajusta los enlaces permanentes para que muestren el nombre de la entrada (`/%postname%/`).
4. Instala y activa el tema **Astra** (para quitar el que viene por defecto) junto con dos plugins de seguridad: **Limit Login Attempts Reloaded** y **WPS Hide Login**.
5. Crea el usuario administrador (`gestor_principal`, evitando usar `admin`) y otros tres usuarios con los roles de **editor**, **autor** y **colaborador**.
6. Crea automáticamente una página y dos entradas publicadas.
7. Asigna todo el directorio al usuario `www-data` y aplica los permisos exactos: `755` a las carpetas, `644` a los archivos y `640` a `wp-config.php`.

![Listado de usuarios y plugins mediante WP-CLI](capturas/5_usuarios_plugins.png)

---

### 3.4. Configuración de HTTPS y HTTP/2 (`provision/https.sh`)
El tercer script prepara el cifrado SSL/TLS y activa HTTP/2:
1. Genera con OpenSSL una clave privada y un certificado autofirmado válido durante un año para `localhost`, añadiendo el campo **Subject Alternative Name (SAN)** (`DNS:localhost,IP:127.0.0.1`) para que los navegadores modernos lo reconozcan bien.
2. Configura dos bloques en Nginx: el puerto `80` redirige todo el tráfico HTTP con un `301` hacia `https://localhost:8443$request_uri`, y el puerto `443` sirve la web con `ssl http2` y protocolos `TLSv1.2` y `TLSv1.3`.
3. Actualiza las rutas `home` y `siteurl` de WordPress a `https://localhost:8443` y pasa un `wp search-replace` en la base de datos para que no haya problemas de contenido mixto (*mixed content*) en enlaces ni imágenes.

![Portal WordPress cargado por HTTPS con título personalizado](capturas/6_1_navegador.png)

![Comprobación del protocolo HTTP/2 (h2) en las herramientas de desarrollador](capturas/6_2_navegador.png)

![Detalles del certificado autofirmado mostrando el campo SAN](capturas/6_3_navegador.png)

---

### 3.5. Refuerzo de Seguridad (`provision/security.sh`)
Por último, este script aplica las medidas de seguridad (*hardening*) tanto en Nginx como en WordPress:
1. **Ocultar versión de Nginx:** Activa `server_tokens off;` en `/etc/nginx/nginx.conf` para que no se vea la versión exacta del servidor web en las cabeceras.
2. **Bloquear edición de archivos en el panel:** Añade `DISALLOW_FILE_EDIT` a `true` en `wp-config.php` mediante WP-CLI para que nadie pueda modificar código de temas o plugins desde WordPress.
3. **Borrar archivos informativos:** Elimina `readme.html` y `license.txt` de la raíz web para no dar pistas innecesarias.
4. **Ocultar versión de WordPress:** Crea un *must-use plugin* (`wp-content/mu-plugins/hide-wp-version.php`) que quita la etiqueta `generator` del HTML y borra los parámetros `?ver=` de los scripts y hojas de estilo.
5. **Cabeceras de seguridad:** Añade `X-Frame-Options`, `X-Content-Type-Options` y `X-XSS-Protection` en Nginx.
6. **Protección del login:** Se apoya en los plugins instalados anteriormente (*Limit Login Attempts Reloaded* para frenar intentos de fuerza bruta y *WPS Hide Login* para ocultar `/wp-admin` moviéndolo a `/login`).

En estas capturas se puede comprobar que el usuario colaborador solo puede enviar a revisión, que han desaparecido los editores de código, que `readme.html` devuelve error 404 y que se pueden subir imágenes de más de 2 MB sin problemas:

![Restricción de publicación para el rol Colaborador (solo permite enviar a revisión)](capturas/7_1_roles_seguridad.png)

![Menú Apariencia sin la opción de Editor de archivos](capturas/7_2_roles_seguridad.png)

![Menú Plugins sin la opción de Editor de archivos](capturas/7_3_roles_seguridad.png)

![Error 404 al intentar acceder a readme.html](capturas/7_4_roles_seguridad.png)

![Subida exitosa de una imagen superior a 2 MB con límite configurado a 64 MB](capturas/7_5_roles_seguridad.png)

---

## 4. Informe de Auditoría de Seguridad con WPScan

Para comprobar si las medidas de seguridad funcionaban de verdad, pasé la herramienta **WPScan** antes y después de aplicar el script `provision/security.sh`.

### Resultado antes del refuerzo
En la primera pasada, con WordPress recién instalado sin proteger, WPScan detectó sin problemas la versión exacta de WordPress, encontró el archivo `readme.html` accesible desde fuera y sacó el listado de usuarios registrados.

![Resultado inicial de WPScan antes del refuerzo (cabecera y versión expuesta)](capturas/2_1_WPScan.png)

![Resultado inicial de WPScan antes del refuerzo (enumeración y hallazgos)](capturas/2_2_WPScan.png)

### Resultado después del refuerzo
Una vez ejecutado `security.sh`, volví a lanzar el escáner y ya no fue capaz de detectar la versión de WordPress ni encontró `readme.html`.

![Resultado de WPScan tras aplicar el bastionado (parte 1)](capturas/3_1_WPScan_refuerzo.png)

![Resultado de WPScan tras aplicar el bastionado (parte 2)](capturas/3_2_WPScan_refuerzo.png)

---

## 5. Problemas Encontrados y Cómo se Resolvieron

1. **Error al descargar WordPress directamente en español (`Error: The requested locale (es_ES) was not found`):**
   * **Qué pasó:** Al ejecutar `wp core download --locale=es_ES`, WP-CLI dio un fallo indicando que no encontraba el paquete de idioma.
   * **Cómo lo solucioné:** Cambié el script `provision/wordpress.sh` para descargar primero WordPress normal (`wp core download`) y, justo después de instalarlo, bajar y activar el español con `wp language core install es_ES` y `wp site switch-language es_ES`.

2. **Fallos al volver a lanzar `vagrant provision` (`ERROR 1045` en MariaDB y archivos duplicados):**
   * **Qué pasó:** Al re-ejecutar el aprovisionamiento con la máquina ya creada, `lemp.sh` intentaba entrar en MariaDB sin contraseña (cuando ya se había puesto en la primera ejecución) y `wordpress.sh` se paraba porque WordPress ya estaba descargado.
   * **Cómo lo solucioné:** Añadí una comprobación en `lemp.sh` para ver si `root` pide contraseña antes de lanzar el SQL, y metí la descarga e instalación de `wordpress.sh` dentro de un condicional que comprueba si ya existe `wp-config.php`.

3. **Error de saltos de línea de Windows (`$'\r': command not found`):**
   * **Qué pasó:** Al crear los scripts `.sh` desde Windows, se guardaron con saltos de línea `CRLF` en lugar de `LF`, lo que hacía que Bash diera errores de sintaxis dentro de Debian.
   * **Cómo lo solucioné:** Limpié los caracteres `\r` con `tr -d '\r'` y añadí un archivo `.gitattributes` con `*.sh text eol=lf` en la raíz del proyecto para que Git mantenga siempre el formato de Linux.

---

## 6. Bibliografía y Uso de Inteligencia Artificial

### Bibliografía
* Documentación oficial de Vagrant: [https://developer.hashicorp.com/vagrant/docs](https://developer.hashicorp.com/vagrant/docs)
* Comandos oficiales de WP-CLI: [https://developer.wordpress.org/cli/commands/](https://developer.wordpress.org/cli/commands/)
* Documentación de Nginx sobre HTTPS y HTTP/2: [https://nginx.org/en/docs/http/configuring_https_servers.html](https://nginx.org/en/docs/http/configuring_https_servers.html)
* Guía de seguridad (Hardening) de WordPress: [https://developer.wordpress.org/advanced-administration/security/hardening/](https://developer.wordpress.org/advanced-administration/security/hardening/)

### Uso de Inteligencia Artificial
* **Herramienta:** Gemini.
* **Fecha:** 12 de diciembre de 2026.
* **Para qué se ha utilizado:** Para estructurar los scripts de aprovisionamiento en Bash, solucionar los fallos y saltos de línea CRLF entre Windows y Linux, y organizar la redacción.
