
variable "name" {
  description = "Prefix for resource names"
  type        = string
  default     = "sec-hub"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "hub_vpc_id" {
  description = "Hub/Security VPC ID"
  type        = string
}

variable "hub_azs" {
  description = "Two AZs for multi-AZ firewall endpoints"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "hub_fw_subnets" {
  description = "Two subnet IDs (one per AZ) where ANFW endpoints will be placed"
  type        = list(string)
}

variable "hub_tgw_route_tables" {
  description = "Two route table IDs for TGW subnets (one per AZ) — these will point to ANFW endpoints"
  type        = list(string)
}

variable "hub_fw_route_tables" {
  description = "Two route table IDs for firewall subnets (one per AZ) — these will point back to TGW"
  type        = list(string)
}

variable "tgw_id" {
  description = "Transit Gateway ID"
  type        = string
}

variable "spoke_cidr" {
  description = "Spoke VPC CIDR to return to from the firewall"
  type        = string
}

variable "log_retention_days" {
  description = "CloudWatch log retention"
  type        = number
  default     = 14
}
