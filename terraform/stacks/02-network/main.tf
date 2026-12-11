data "azurerm_resource_group" "spoke" {
  for_each = local.spokes
  name     = "rg-${each.key}-${local.region_code}-01" # created by 01-identity
}

locals {
  region_code = "sdc"

  tags = {
    team         = "itops"
    env          = "lab"
    phase        = "02-network"
    owner        = var.owner
    "managed-by" = "terraform"
  }

  hub_cidr = "10.10.0.0/22"

  spokes = {
    swe = {
      cidr    = "10.20.0.0/22"
      subnets = { app = "10.20.0.0/24", pe = "10.20.1.0/24" }
    }
    ai = {
      cidr    = "10.30.0.0/22"
      subnets = { data = "10.30.0.0/24", pe = "10.30.1.0/24" }
    }
  }

  spoke_subnets = merge([
    for spoke, s in local.spokes : {
      for name, cidr in s.subnets : "${spoke}-${name}" => { spoke = spoke, name = name, cidr = cidr }
    }
  ]...)

  private_dns_zones = [
    "privatelink.blob.core.windows.net",
    "privatelink.vaultcore.azure.net",
    "privatelink.database.windows.net",
  ]
}

resource "azurerm_resource_group" "hub" {
  name     = "rg-network-hub-${local.region_code}-01"
  location = var.location
  tags     = local.tags
}

# Azure auto-creates NetworkWatcherRG without tags when the first VNet appears, which
# the 00-guardrails tag policy denies. Owning the watcher here avoids that.
resource "azurerm_network_watcher" "this" {
  name                = "nw-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.hub.name
  location            = var.location
  tags                = local.tags
}

# ---------------------------------------------------------------------------
# Hub
# ---------------------------------------------------------------------------

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.hub.name
  location            = var.location
  address_space       = [local.hub_cidr]
  tags                = local.tags

  depends_on = [azurerm_network_watcher.this]
}

resource "azurerm_subnet" "hub" {
  for_each = {
    "snet-shared"                   = "10.10.0.0/24"
    "AzureFirewallSubnet"           = "10.10.1.0/26"
    "AzureFirewallManagementSubnet" = "10.10.1.64/26"
    "AzureBastionSubnet"            = "10.10.1.128/26"
  }
  name                 = each.key
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [each.value]
}

# ---------------------------------------------------------------------------
# Spokes (in the team resource groups from 01-identity)
# ---------------------------------------------------------------------------

resource "azurerm_virtual_network" "spoke" {
  for_each            = local.spokes
  name                = "vnet-${each.key}-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.spoke[each.key].name
  location            = var.location
  address_space       = [each.value.cidr]
  tags                = merge(local.tags, { team = each.key })

  depends_on = [azurerm_network_watcher.this]
}

resource "azurerm_subnet" "spoke" {
  for_each             = local.spoke_subnets
  name                 = "snet-${each.value.name}"
  resource_group_name  = data.azurerm_resource_group.spoke[each.value.spoke].name
  virtual_network_name = azurerm_virtual_network.spoke[each.value.spoke].name
  address_prefixes     = [each.value.cidr]
}

resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  for_each                  = local.spokes
  name                      = "peer-hub-to-${each.key}"
  resource_group_name       = azurerm_resource_group.hub.name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.spoke[each.key].id
  allow_forwarded_traffic   = true
}

resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  for_each                  = local.spokes
  name                      = "peer-${each.key}-to-hub"
  resource_group_name       = data.azurerm_resource_group.spoke[each.key].name
  virtual_network_name      = azurerm_virtual_network.spoke[each.key].name
  remote_virtual_network_id = azurerm_virtual_network.hub.id
  allow_forwarded_traffic   = true
}

# ---------------------------------------------------------------------------
# NSGs: one per spoke workload subnet. Default rules deny inbound from the internet.
# ---------------------------------------------------------------------------

resource "azurerm_network_security_group" "spoke" {
  for_each            = { for k, v in local.spoke_subnets : k => v if v.name != "pe" }
  name                = "nsg-${each.value.spoke}-${each.value.name}-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.spoke[each.value.spoke].name
  location            = var.location
  tags                = merge(local.tags, { team = each.value.spoke })

  security_rule {
    name                       = "allow-ssh-from-hub"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = local.hub_cidr # Bastion lives in the hub
    destination_address_prefix = "*"
  }

  dynamic "security_rule" {
    for_each = each.value.name == "app" ? [1] : []
    content {
      name                       = "allow-http-in"
      priority                   = 110
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "80"
      source_address_prefix      = "*" # Load balancer front end (03-compute-storage)
      destination_address_prefix = "*"
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "spoke" {
  for_each                  = azurerm_network_security_group.spoke
  subnet_id                 = azurerm_subnet.spoke[each.key].id
  network_security_group_id = each.value.id
}

# ---------------------------------------------------------------------------
# Private DNS zones, linked to hub and spokes, for phase 3 private endpoints.
# ---------------------------------------------------------------------------

resource "azurerm_private_dns_zone" "this" {
  for_each            = toset(local.private_dns_zones)
  name                = each.key
  resource_group_name = azurerm_resource_group.hub.name
  tags                = local.tags
}

locals {
  all_vnets = merge(
    { hub = azurerm_virtual_network.hub.id },
    { for k, v in azurerm_virtual_network.spoke : k => v.id },
  )
  dns_links = merge([
    for zone in local.private_dns_zones : {
      for vnet, id in local.all_vnets : "${zone}|${vnet}" => { zone = zone, vnet = vnet, id = id }
    }
  ]...)
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each             = local.dns_links
  name                 = "link-${each.value.vnet}"
  private_dns_zone_id  = azurerm_private_dns_zone.this[each.value.zone].id
  virtual_network_id   = each.value.id
  registration_enabled = false
  tags                 = local.tags
}

# ---------------------------------------------------------------------------
# VNet flow logs (NSG flow logs are retired for new deployments).
# ---------------------------------------------------------------------------

resource "random_string" "flowlogs" {
  length  = 5
  upper   = false
  special = false
}

# tflint-ignore: azurerm_resources_missing_prevent_destroy # lab phases are destroyable by design (terraform-destroy workflow)
resource "azurerm_storage_account" "flowlogs" {
  count                    = var.enable_flow_logs ? 1 : 0
  name                     = "stflowlogs${local.region_code}${random_string.flowlogs.result}"
  resource_group_name      = azurerm_resource_group.hub.name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  # Network Watcher writes flow logs with the account key; check current docs before disabling.
  shared_access_key_enabled       = true
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

resource "azurerm_network_watcher_flow_log" "vnet" {
  for_each             = var.enable_flow_logs ? local.all_vnets : {}
  name                 = "fl-${each.key}-${local.region_code}-01"
  network_watcher_name = azurerm_network_watcher.this.name
  resource_group_name  = azurerm_resource_group.hub.name
  location             = var.location
  target_resource_id   = each.value
  storage_account_id   = azurerm_storage_account.flowlogs[0].id
  enabled              = true
  version              = 2
  tags                 = local.tags

  retention_policy {
    enabled = true
    days    = 7
  }
}

# ---------------------------------------------------------------------------
# Bastion (off by default)
# ---------------------------------------------------------------------------

resource "azurerm_public_ip" "bastion" {
  count               = var.enable_bastion && var.bastion_sku != "Developer" ? 1 : 0
  name                = "pip-bastion-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.hub.name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.tags
}

resource "azurerm_bastion_host" "this" {
  count               = var.enable_bastion ? 1 : 0
  name                = "bas-hub-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.hub.name
  location            = var.location
  sku                 = var.bastion_sku
  virtual_network_id  = var.bastion_sku == "Developer" ? azurerm_virtual_network.hub.id : null
  tags                = local.tags

  dynamic "ip_configuration" {
    for_each = var.bastion_sku == "Developer" ? [] : [1]
    content {
      name                 = "ipconfig"
      subnet_id            = azurerm_subnet.hub["AzureBastionSubnet"].id
      public_ip_address_id = azurerm_public_ip.bastion[0].id
    }
  }
}

# ---------------------------------------------------------------------------
# Azure Firewall Basic + forced routing from spokes (off by default, expensive)
# ---------------------------------------------------------------------------

resource "azurerm_public_ip" "firewall" {
  for_each            = var.enable_firewall ? toset(["data", "mgmt"]) : toset([])
  name                = "pip-afw-${each.key}-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.hub.name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.tags
}

resource "azurerm_firewall_policy" "this" {
  count               = var.enable_firewall ? 1 : 0
  name                = "afwp-hub-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.hub.name
  location            = var.location
  sku                 = "Basic"
  tags                = local.tags
}

resource "azurerm_firewall_policy_rule_collection_group" "this" {
  count              = var.enable_firewall ? 1 : 0
  name               = "rcg-lab"
  firewall_policy_id = azurerm_firewall_policy.this[0].id
  priority           = 100

  network_rule_collection {
    name     = "allow-spoke-to-spoke"
    priority = 100
    action   = "Allow"
    rule {
      name                  = "spokes"
      protocols             = ["Any"]
      source_addresses      = [for s in local.spokes : s.cidr]
      destination_addresses = [for s in local.spokes : s.cidr]
      destination_ports     = ["*"]
    }
  }

  application_rule_collection {
    name     = "allow-os-updates"
    priority = 200
    action   = "Allow"
    rule {
      name              = "ubuntu"
      source_addresses  = [for s in local.spokes : s.cidr]
      destination_fqdns = ["*.ubuntu.com", "*.canonical.com"]
      protocols {
        type = "Http"
        port = 80
      }
      protocols {
        type = "Https"
        port = 443
      }
    }
  }
}

resource "azurerm_firewall" "this" {
  count               = var.enable_firewall ? 1 : 0
  name                = "afw-hub-${local.region_code}-01"
  resource_group_name = azurerm_resource_group.hub.name
  location            = var.location
  sku_name            = "AZFW_VNet"
  sku_tier            = "Basic"
  firewall_policy_id  = azurerm_firewall_policy.this[0].id
  tags                = local.tags

  ip_configuration {
    name                 = "ipconfig"
    subnet_id            = azurerm_subnet.hub["AzureFirewallSubnet"].id
    public_ip_address_id = azurerm_public_ip.firewall["data"].id
  }

  management_ip_configuration {
    name                 = "mgmt"
    subnet_id            = azurerm_subnet.hub["AzureFirewallManagementSubnet"].id
    public_ip_address_id = azurerm_public_ip.firewall["mgmt"].id
  }
}

resource "azurerm_route_table" "spoke" {
  for_each            = var.enable_firewall ? local.spokes : {}
  name                = "rt-${each.key}-${local.region_code}-01"
  resource_group_name = data.azurerm_resource_group.spoke[each.key].name
  location            = var.location
  tags                = merge(local.tags, { team = each.key })

  route {
    name                   = "default-via-firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = azurerm_firewall.this[0].ip_configuration[0].private_ip_address
  }
}

resource "azurerm_subnet_route_table_association" "spoke" {
  for_each       = var.enable_firewall ? { for k, v in local.spoke_subnets : k => v if v.name != "pe" } : {}
  subnet_id      = azurerm_subnet.spoke[each.key].id
  route_table_id = azurerm_route_table.spoke[each.value.spoke].id
}
