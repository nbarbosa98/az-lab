output "hub_vnet_id" {
  value = azurerm_virtual_network.hub.id
}

output "spoke_subnet_ids" {
  value = { for k, s in azurerm_subnet.spoke : k => s.id }
}

output "private_dns_zone_ids" {
  value = { for k, z in azurerm_private_dns_zone.this : k => z.id }
}

output "firewall_private_ip" {
  value = var.enable_firewall ? azurerm_firewall.this[0].ip_configuration[0].private_ip_address : null
}
