
output "anfw_arn" {
  value = aws_networkfirewall_firewall.fw.arn
}

output "anfw_endpoint_ids_by_az" {
  value = {
    for az, st in aws_networkfirewall_firewall.fw.firewall_status[0].sync_states :
    az => st.attachment[0].endpoint_id
  }
}

output "log_group" {
  value = aws_cloudwatch_log_group.anfw.name
}
