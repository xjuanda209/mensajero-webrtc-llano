#!/usr/bin/env bash
# Instala la interfaz web oficial de Incus (incus-ui-canonical) en el anfitrión de Incus.
# El paquete solo está en el repositorio Zabbly (el de Ubuntu no lo trae), así que se agrega
# ese repositorio; apt actualiza Incus a la versión de Zabbly sin tocar los contenedores.
# La interfaz la sirve el propio demonio de Incus en https://<IP>:<PUERTO>/ui
#
# Uso (en la VM, desde la raíz del repo):  bash scripts/instalar_incus_ui.sh [puerto]
set -euo pipefail
PUERTO="${1:-8443}"

if ! grep -rqs "pkgs.zabbly.com" /etc/apt/sources.list.d/; then
  echo "== Agregando el repositorio Zabbly"
  sudo mkdir -p /etc/apt/keyrings
  sudo curl -fsSL https://pkgs.zabbly.com/key.asc -o /etc/apt/keyrings/zabbly.asc
  . /etc/os-release
  sudo tee /etc/apt/sources.list.d/zabbly-incus-stable.sources >/dev/null <<EOF
Enabled: yes
Types: deb
URIs: https://pkgs.zabbly.com/incus/stable
Suites: ${VERSION_CODENAME}
Components: main
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/zabbly.asc
EOF
fi

echo "== Instalando Incus (Zabbly) y la interfaz web"
sudo apt-get update
sudo apt-get install -y incus incus-ui-canonical

echo "== Incus escuchando en la red, puerto ${PUERTO}"
sudo incus config set core.https_address ":${PUERTO}"

echo
incus version
incus list
echo
echo "Listo. Desde tu navegador abre:  https://<IP de esta máquina>:${PUERTO}"
echo "IPs de esta máquina: $(hostname -I)"
echo "En VirtualBox usa la de la red solo-anfitrión (192.168.56.20)."
echo "La primera vez la interfaz te guía para crear el certificado de acceso;"
echo "luego registra el .crt con:  incus config trust add-certificate incus-ui.crt"
