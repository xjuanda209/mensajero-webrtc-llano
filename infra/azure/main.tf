# Mensajero WebRTC en Azure: una VM Ubuntu que, al arrancar, instala Incus (+ Incus UI),
# coturn y Terraform, clona este repositorio y despliega los mismos contenedores que en local
# (nodo1, nodo2, pasarela) con el dominio público y certificado de Let's Encrypt.
#
#   az login
#   terraform init
#   terraform apply

data "http" "mi_ip" {
  url = "https://api.ipify.org"
}

locals {
  mi_ip     = var.mi_ip != "" ? var.mi_ip : chomp(data.http.mi_ip.response_body)
  fqdn      = "${var.etiqueta_dns}.${var.region}.cloudapp.azure.com"
  cert_ui   = var.certificado_incus_ui != "" ? file(pathexpand(var.certificado_incus_ui)) : ""
  etiquetas = { proyecto = "mensajero-webrtc", curso = "sistemas-distribuidos-utp" }
}

# Secreto compartido entre coturn y los servidores de señalización (credenciales TURN temporales)
resource "random_password" "turn" {
  length  = 32
  special = false
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-${var.prefijo}"
  location = var.region
  tags     = local.etiquetas
}

resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.prefijo}"
  address_space       = ["10.20.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.etiquetas
}

resource "azurerm_subnet" "subred" {
  name                 = "snet-${var.prefijo}"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.20.1.0/24"]
}

resource "azurerm_public_ip" "ip" {
  name                = "pip-${var.prefijo}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = var.etiqueta_dns
  tags                = local.etiquetas
}

# Firewall: la app y el TURN abiertos a Internet; SSH y el panel de Incus solo desde tu IP.
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-${var.prefijo}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.etiquetas

  security_rule {
    name                       = "ssh-admin"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "${local.mi_ip}/32"
    destination_address_prefix = "*"
  }
  security_rule {
    name                       = "incus-ui-admin"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8443"
    source_address_prefix      = "${local.mi_ip}/32"
    destination_address_prefix = "*"
  }
  security_rule {
    name                       = "web-http-https"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["80", "443"]
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
  security_rule {
    name                       = "turn-3478"
    priority                   = 210
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "3478"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
  security_rule {
    name                       = "turn-relay-udp"
    priority                   = 220
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_port_range          = "*"
    destination_port_range     = "49160-49200"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface" "nic" {
  name                = "nic-${var.prefijo}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.etiquetas

  ip_configuration {
    name                          = "principal"
    subnet_id                     = azurerm_subnet.subred.id
    private_ip_address_allocation = "Static"
    private_ip_address            = "10.20.1.10"
    public_ip_address_id          = azurerm_public_ip.ip.id
  }
}

resource "azurerm_network_interface_security_group_association" "nic_nsg" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-${var.prefijo}"
  computer_name         = "${var.prefijo}-azure"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  size                  = var.tamano_vm
  admin_username        = var.usuario
  network_interface_ids = [azurerm_network_interface.nic.id]
  tags                  = local.etiquetas

  admin_ssh_key {
    username   = var.usuario
    public_key = file(pathexpand(var.llave_ssh_publica))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = var.disco_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    usuario     = var.usuario
    fqdn        = local.fqdn
    ip_publica  = azurerm_public_ip.ip.ip_address
    ip_privada  = "10.20.1.10"
    turn_secret = random_password.turn.result
    repositorio = var.repositorio
    rama        = var.rama
    cert_ui     = local.cert_ui
  }))

  depends_on = [azurerm_network_interface_security_group_association.nic_nsg]
}

# Apagado automático diario (ahorra crédito si olvidas apagarla).
resource "azurerm_dev_test_global_vm_shutdown_schedule" "apagado" {
  virtual_machine_id    = azurerm_linux_virtual_machine.vm.id
  location              = azurerm_resource_group.rg.location
  enabled               = true
  daily_recurrence_time = var.apagado_diario
  timezone              = var.zona_horaria

  notification_settings {
    enabled = false
  }
}
