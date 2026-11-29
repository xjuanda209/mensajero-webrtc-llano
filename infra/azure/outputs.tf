output "mensajero" {
  description = "Dirección pública del mensajero (Let's Encrypt)"
  value       = "https://${local.fqdn}"
}

output "panel_incus" {
  description = "Incus UI (solo accesible desde tu IP)"
  value       = "https://${local.fqdn}:8443"
}

output "ip_publica" {
  value = azurerm_public_ip.ip.ip_address
}

output "ssh" {
  value = "ssh ${var.usuario}@${azurerm_public_ip.ip.ip_address}"
}

output "ver_progreso" {
  description = "La instalación tarda 8-15 minutos después del apply"
  value       = "ssh ${var.usuario}@${azurerm_public_ip.ip.ip_address} sudo tail -f /var/log/despliegue-mensajero.log"
}

output "ip_autorizada" {
  description = "IP desde la que se permite SSH y el panel"
  value       = local.mi_ip
}

output "encender_apagar" {
  value = "az vm start -g ${azurerm_resource_group.rg.name} -n ${azurerm_linux_virtual_machine.vm.name}   |   az vm deallocate -g ${azurerm_resource_group.rg.name} -n ${azurerm_linux_virtual_machine.vm.name}"
}
