
# AWS Network Firewall + Transit Gateway — Centralized Inspection (Terraform)

Turnkey Terraform to deploy a **Security/Hub VPC** with **AWS Network Firewall (ANFW)**
and steer traffic from **spoke VPCs** through the firewall via **AWS Transit Gateway (TGW)**.
Designed for **multi‑AZ**, centralized inspection, and easy drop‑in to existing environments.

> Choose this when you want a **managed AWS‑native firewall** instead of GWLB + third‑party appliances.

## 📐 Architecture (high‑level)

Spoke VPC(s) → **TGW (Spoke RT)** → **Hub TGW Subnets** → **ANFW Endpoints (per‑AZ)** → **ANFW** → **Hub FW Subnets** → **TGW (Inspection RT)** → Destination

- Per‑AZ steering for symmetry.
- TGW uses **separate route tables** (Spoke / Inspection) as a best practice.
- Logging to **CloudWatch Logs** built‑in.

## ⚙️ What this module creates

- ANFW **rule groups** (placeholder stateless + stateful)
- ANFW **firewall policy** and **multi‑AZ firewall**
- **Routes**: TGW subnets → ANFW endpoints; FW subnets → TGW
- Logging config (ALERT + FLOW) → CloudWatch Logs

> **Not** created: VPCs, subnets, TGW, TGW attachments, and the TGW route‑table associations.
  Supply those IDs from your landing zone/IaC, or extend this repo.

## 🚀 Quick start

```bash
# 1) Clone
git clone https://github.com/<your-username>/aws-anfw-tgw-central-inspection.git
cd aws-anfw-tgw-central-inspection/terraform

# 2) Copy example variables and edit
cp example.tfvars my.tfvars
# Edit my.tfvars with your VPC/subnet/route-table/TGW IDs

# 3) Init & apply
terraform init
terraform apply -var-file=my.tfvars
```

## 🔧 Required Inputs

See `variables.tf`. At minimum:

- `region` — e.g., `us-east-1`
- `hub_vpc_id` — Security/Hub VPC ID
- `hub_azs` — two AZs, e.g. `["us-east-1a","us-east-1b"]`
- `hub_fw_subnets` — two subnet IDs (for ANFW endpoints)
- `hub_tgw_route_tables` — two route table IDs for the TGW subnets (one per AZ)
- `hub_fw_route_tables` — two route table IDs for the firewall subnets (one per AZ)
- `tgw_id` — your Transit Gateway ID
- `spoke_cidr` — a spoke VPC CIDR to return to (repeat or extend for more spokes)

## 📝 Example (minimal)

See `example.tfvars` for a filled template.

## 🛡️ Rules

Replace placeholder rules in `aws_networkfirewall_rule_group` resources with your
organization’s Suricata rules or managed rule groups.

## 🧰 Extending

- Add more spokes by adding additional `aws_route` in `hub_fw_route_tables` to each spoke CIDR.
- Central egress: add another route in TGW **Inspection RT** towards an egress VPC.

## 📚 References

- AWS Network Firewall — Developer Guide: https://docs.aws.amazon.com/network-firewall/latest/developerguide/
- VPC routing to ANFW endpoints: https://docs.aws.amazon.com/network-firewall/latest/developerguide/arch-fw-placement.html
- Transit Gateway route tables: https://docs.aws.amazon.com/vpc/latest/tgw/tgw-route-tables.html

## 📜 License

MIT — see `LICENSE`.
