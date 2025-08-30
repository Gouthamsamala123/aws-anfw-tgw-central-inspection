
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.40"
    }
  }
}

provider "aws" {
  region = var.region
}

# ---------- Stateless & Stateful rule groups (placeholders) ----------
resource "aws_networkfirewall_rule_group" "stateless_defaults" {
  capacity = 100
  name     = "${var.name}-stateless"
  type     = "STATELESS"

  rule_group {
    stateless_rules_and_custom_actions {
      stateless_rules {
        priority = 1
        rule_definition {
          actions = ["aws:forward_to_sfe"]
          match_attributes {
            protocols = [6, 17] # TCP, UDP
          }
        }
      }
    }
  }

  tags = { Name = "${var.name}-stateless" }
}

resource "aws_networkfirewall_rule_group" "stateful_defaults" {
  capacity = 100
  name     = "${var.name}-stateful"
  type     = "STATEFUL"

  rule_group {
    rules_source {
      rules_string = <<-EOT
        # Replace with your Suricata rules (examples below pass all)
        pass tcp any any -> any any (sid:1; rev:1;)
        pass udp any any -> any any (sid:2; rev:1;)
      EOT
    }
  }

  tags = { Name = "${var.name}-stateful" }
}

# ---------- Firewall policy ----------
resource "aws_networkfirewall_firewall_policy" "policy" {
  name = "${var.name}-policy"

  firewall_policy {
    stateless_default_actions          = ["aws:forward_to_sfe"]
    stateless_fragment_default_actions = ["aws:drop"]

    stateless_rule_group_references {
      priority     = 100
      resource_arn = aws_networkfirewall_rule_group.stateless_defaults.arn
    }

    stateful_rule_group_references {
      resource_arn = aws_networkfirewall_rule_group.stateful_defaults.arn
    }
  }

  tags = { Name = "${var.name}-policy" }
}

# ---------- Firewall (multi-AZ) ----------
resource "aws_networkfirewall_firewall" "fw" {
  name                = "${var.name}-anfw"
  firewall_policy_arn = aws_networkfirewall_firewall_policy.policy.arn
  vpc_id              = var.hub_vpc_id

  dynamic "subnet_mapping" {
    for_each = toset(var.hub_fw_subnets)
    content {
      subnet_id = subnet_mapping.value
    }
  }

  delete_protection                 = false
  firewall_policy_change_protection = false
  subnet_change_protection          = false

  tags = { Name = "${var.name}-anfw" }
}

# ---------- Logging ----------
resource "aws_cloudwatch_log_group" "anfw" {
  name              = "/aws/anfw/${var.name}"
  retention_in_days = var.log_retention_days
}

resource "aws_networkfirewall_logging_configuration" "logs" {
  firewall_arn = aws_networkfirewall_firewall.fw.arn

  logging_configuration {
    log_destination_config {
      log_destination      = { logGroup = aws_cloudwatch_log_group.anfw.name }
      log_destination_type = "CloudWatchLogs"
      log_type             = "ALERT"
    }
    log_destination_config {
      log_destination      = { logGroup = aws_cloudwatch_log_group.anfw.name }
      log_destination_type = "CloudWatchLogs"
      log_type             = "FLOW"
    }
  }
}

# ---------- Routing (steer traffic through ANFW) ----------
# 1) TGW subnets' route tables -> ANFW VPC endpoints (per AZ)
resource "aws_route" "tgw_rt_to_anfw_az1" {
  route_table_id         = var.hub_tgw_route_tables[0]
  destination_cidr_block = "0.0.0.0/0"
  vpc_endpoint_id        = aws_networkfirewall_firewall.fw.firewall_status[0].
                            sync_states[var.hub_azs[0]].attachment[0].endpoint_id
}

resource "aws_route" "tgw_rt_to_anfw_az2" {
  route_table_id         = var.hub_tgw_route_tables[1]
  destination_cidr_block = "0.0.0.0/0"
  vpc_endpoint_id        = aws_networkfirewall_firewall.fw.firewall_status[0].
                            sync_states[var.hub_azs[1]].attachment[0].endpoint_id
}

# 2) Firewall subnets' route tables -> TGW (return to spokes)
resource "aws_route" "fw_rt_to_tgw_spoke_az1" {
  route_table_id         = var.hub_fw_route_tables[0]
  destination_cidr_block = var.spoke_cidr
  transit_gateway_id     = var.tgw_id
}

resource "aws_route" "fw_rt_to_tgw_spoke_az2" {
  route_table_id         = var.hub_fw_route_tables[1]
  destination_cidr_block = var.spoke_cidr
  transit_gateway_id     = var.tgw_id
}
