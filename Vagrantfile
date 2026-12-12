# -*- mode: ruby -*-
# vi: set ft=ruby :

# Cargar variables desde .env si existe
env_vars = {}
if File.exist?(".env")
  File.readlines(".env").each do |line|
    line = line.strip
    next if line.empty? || line.start_with?("#")
    key, value = line.split("=", 2)
    env_vars[key] = value.gsub(/\A['"]|['"]\z/, "") if key && value
  end
end

Vagrant.configure("2") do |config|
  # Imagen Debian 12 oficial
  config.vm.box = "debian/bookworm64"
  config.vm.hostname = env_vars["VM_HOSTNAME"] || "lemp-Cristhian"

  # Mapeo de puertos solicitado (8080->80 y 8443->443)
  config.vm.network "forwarded_port", guest: 80, host: 8080, auto_correct: true
  config.vm.network "forwarded_port", guest: 443, host: 8443, auto_correct: true

  # Recursos recomendados para VirtualBox
  config.vm.provider "virtualbox" do |vb|
    vb.name = env_vars["VM_HOSTNAME"] || "lemp-Cristhian"
    vb.memory = "2048"
    vb.cpus = 2
  end

  # Aprovisionamiento secuencial pasando las variables de entorno
  config.vm.provision "shell", path: "provision/lemp.sh", env: env_vars
  config.vm.provision "shell", path: "provision/wordpress.sh", env: env_vars
  config.vm.provision "shell", path: "provision/https.sh", env: env_vars
  # Nota: comento security.sh en la primera ejecución para pasar WPScan antes
  config.vm.provision "shell", path: "provision/security.sh", env: env_vars
end
