# ****************************************************************************************************** #
# ******************************** VPC/Subnet/Flow Log Resources *************************************** #
# ****************************************************************************************************** #

data "aws_availability_zones" "main" {
  state = "available"
}


resource "aws_internet_gateway" "main" {
  vpc_id  = aws_vpc.main.id
  tags    = var.inetgw_tag_map
}

resource "aws_vpc" "main" {
  cidr_block           = var.cidr_block
  enable_dns_support   = "true"
  enable_dns_hostnames = "true"
  instance_tenancy     = var.instance_tenancy
  tags                 = var.tag_map
}

# Remove all rules in the VPC's Default Security Group
resource "aws_default_security_group" "default" {
  vpc_id  = aws_vpc.main.id
  tags    = var.default_vpc_security_group_tag_map
}

# ---------------------------------------------------------
# Flow Log Resources:
# ---------------------------------------------------------

# S3:

data "aws_s3_bucket" "flow_logs" {
  count   = var.enable_flow_logs_s3 && var.flow_log_bucket != "" ? 1 : 0
  bucket  = var.flow_log_bucket
}

# Next two resources modified per: 
# https://registry.terraform.io/providers/hashicorp/aws/latest/docs/guides/version-4-upgrade#acl-argument
resource "aws_s3_bucket" "flow_logs" {
  count         = var.flow_log_bucket == "" && var.enable_flow_logs_s3 ? 1 : 0
  # acl           = "private"
  force_destroy = true
  tags          = var.tag_map
}

resource "aws_s3_bucket_acl" "flow_logs" {
  count   = var.flow_log_bucket == "" && var.enable_flow_logs_s3 ? 1 : 0
  bucket  = aws_s3_bucket.flow_logs[0].id
  acl     = "private"
}

resource "aws_flow_log" "flow_logs_s3" {
  count                = var.enable_flow_logs_s3 ? 1 : 0
  log_destination      = var.flow_log_bucket != "" ? data.aws_s3_bucket.flow_logs[0].arn : aws_s3_bucket.flow_logs[0].arn
  log_destination_type = "s3"
  traffic_type         = "ALL"
  vpc_id               = aws_vpc.main.id
  
  # Default AWS VPC Flow Log Format:
  # log_format           = "$${version} $${account-id} $${interface-id} $${srcaddr} $${dstaddr} $${srcport} $${dstport} $${protocol} $${bytes} $${packets} $${start} $${end} $${action} $${log-status}"

  # Note: AWS VPC Flow Log Format with ALL the Metadata fields AWS provides (Adding new to the end):
  log_format           = "$${version} $${account-id} $${interface-id} $${srcaddr} $${dstaddr} $${srcport} $${dstport} $${protocol} $${bytes} $${packets} $${start} $${end} $${action} $${log-status} $${vpc-id} $${subnet-id} $${instance-id} $${type} $${pkt-srcaddr} $${pkt-dstaddr} $${tcp-flags}"
                          
  tags                 = var.flowlog_tag_map
}

# CloudWatch:
resource "aws_cloudwatch_log_group" "flow_logs_cloudwatch_loggroup" {
  count             = var.enable_flow_logs_cloudwatch ? 1 : 0
  name              = "${aws_vpc.main.id}-flowloggroup"
  retention_in_days = var.loggroup_retention_in_days
}

resource "aws_flow_log" "flow_logs_cloudwatch" {
  count                = var.enable_flow_logs_cloudwatch ? 1 : 0
  iam_role_arn         = aws_iam_role.cloudwatch_role[count.index].arn
  log_destination      = aws_cloudwatch_log_group.flow_logs_cloudwatch_loggroup[count.index].arn
  log_destination_type = "cloud-watch-logs"
  traffic_type         = "ALL"
  vpc_id               = aws_vpc.main.id
  tags                 = var.flowlog_tag_map
}

# ------------------------------------------------------
# NAT Gateway Resources
# ------------------------------------------------------

locals {
  nat_gateway_eip_ids = length(var.gateway_eip_ids) != 0 ? var.gateway_eip_ids : aws_eip.nat.*.id
}

resource "aws_eip" "nat" {
  count  = length(var.gateway_eip_ids) == 0 ? var.nat_instances : 0
  domain    = "vpc"
  tags   = var.natgw_tag_map
}

variable "gateway_eip_ids" {
  description = "EIP IDs to use in lieu of creating elastic IPs to attach to nat-gws. Note, this MUST be => var.nat_instances or 0"
  default     = []
}

resource "aws_nat_gateway" "main" {
  count          = var.nat_instances
  allocation_id  = element(local.nat_gateway_eip_ids, count.index)
  subnet_id      = element(aws_subnet.public.*.id, count.index)
  depends_on     = [aws_internet_gateway.main]
  tags           = var.natgw_tag_map
}

# ------------------------------------------------------
# Routes Resources
# ------------------------------------------------------

# Public
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  tags   = local.tag_map_subnets["public"]
}

resource "aws_route" "public" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  count           = var.subnet_map["public"]
  subnet_id       = element(aws_subnet.public.*.id, count.index)
  route_table_id  = aws_route_table.public.id
}

# Private
resource "aws_route_table" "private" {
  count   = var.nat_instances
  vpc_id  = aws_vpc.main.id
  tags    = local.tag_map_subnets["private"]
}

resource "aws_route" "private_route" {
  count                   = var.nat_instances
  route_table_id          = element(aws_route_table.private.*.id, count.index)
  destination_cidr_block  = "0.0.0.0/0"
  nat_gateway_id          = element(aws_nat_gateway.main.*.id, count.index)
}

resource "aws_route_table_association" "private" {
  count           = var.subnet_map["private"]
  subnet_id       = element(aws_subnet.private.*.id, count.index)
  route_table_id  = element(aws_route_table.private.*.id, count.index)
}

# Isolated
# Create the isolated route table and routes
# if an isolated subnet(s) is/are created.
resource "aws_route_table" "isolated" {
  count   = (var.enable_isolated_subnet == true ? 1 : 0)
  vpc_id  = aws_vpc.main.id
  tags    = local.tag_map_subnets["isolated"]
}

resource "aws_route_table_association" "isolated" {
  depends_on      = [
    aws_vpc.main,
    aws_subnet.isolated,
    aws_route_table.isolated
  ]
  count           = var.subnet_map["isolated"]
  subnet_id       = element(aws_subnet.isolated.*.id, count.index)
  route_table_id  = aws_route_table.isolated[count.index].id
}


# ------------------------------------------------------
# Subnet Resources
# ------------------------------------------------------

variable "tag_map_subnets" {
  description = "Additional tags to add to specific layers of subnets generated by this module. For instance, EKS managed node groups require subnets-in-use have certain tags applied to them; you could do so via `tag_map_subnets = { private = { \"kubernetes.io/cluster/cluster-name\" = \"shared\" } }`"

  default = {
    public   = {}
    private  = {}
    isolated = {}
  }
}

locals {
  tag_name        = contains(keys(var.tag_map), "Name") ? var.tag_map["Name"] : "layer"
  tag_map_subnets = {
    public   = merge(var.tag_map, lookup(var.tag_map_subnets, "public", {}), { "Name" = join("-", [local.tag_name, "public"]) })
    private  = merge(var.tag_map, lookup(var.tag_map_subnets, "private", {}), { "Name" = join("-", [local.tag_name, "private"]) })
    isolated = merge(var.tag_map, lookup(var.tag_map_subnets, "isolated", {}), { "Name" = join("-", [local.tag_name, "isolated"]) })
  }
}

resource "aws_subnet" "public" {
  count                    = var.subnet_map["public"]
  vpc_id                   = aws_vpc.main.id
  cidr_block               = cidrsubnet(var.cidr_block, var.addsubnetbits["public"], count.index + var.netnumber_shift_map["public"])
  availability_zone        = element(data.aws_availability_zones.main.names, count.index % var.az_width)
  map_public_ip_on_launch  = var.map_public_ip_on_launch_publicsubnet # Was hardcoded to true now defaults to false unless overridden by user of module.
  tags                     = local.tag_map_subnets["public"]
}

resource "aws_subnet" "private" {
  count                    = var.subnet_map["private"]
  vpc_id                   = aws_vpc.main.id
  cidr_block               = cidrsubnet(var.cidr_block, var.addsubnetbits["private"], count.index + var.netnumber_shift_map["private"])
  availability_zone        = element(data.aws_availability_zones.main.names, count.index % var.az_width)
  map_public_ip_on_launch  = "false"
  tags                     = local.tag_map_subnets["private"]
}

resource "aws_subnet" "isolated" {
  count                    = var.subnet_map["isolated"]
  vpc_id                   = aws_vpc.main.id
  cidr_block               = cidrsubnet(var.cidr_block, var.addsubnetbits["isolated"], count.index + var.netnumber_shift_map["isolated"])
  availability_zone        = element(data.aws_availability_zones.main.names, count.index % var.az_width)
  map_public_ip_on_launch  = "false"
  tags                     = local.tag_map_subnets["isolated"]
}

