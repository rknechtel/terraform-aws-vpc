variable "az_width" {
  description = "Controls how many AvailabilityZones this VPC should try to span per subnet layer. Note, if var.az_width is greater than the actual AZs in a given region, this will place subnets will start over in the 0-th AZ."
  default     = "3"
}

variable "cidr_block" {
  description = "The CIDR block this VPC will cover."
  default     = "10.0.0.0/16"
}

variable "instance_tenancy" {
  description = "Controls whether instances in this VPC launch with dedicated tenancy or not. By default they do not."
  default     = "default"
}

variable "nat_instances" {
  description = "The number of NAT gateways to install. Note, this number must greater than or equal to var.subnet_map.private."
  default     = "3"
}

variable "netnumber_shift_map" {
  description = "This variable controls the shift in subnet creation between the three basic subnet-types."

  default = {
    public   = "0"
    private  = "9"
    isolated = "18"
  }
}

variable "addsubnetbits" {
  description = "This controls subnet size. Default is 5, which against a /16 gives a subnet size of /21 with 2045 addresses."

  default = {
    public   = 5
    private  = 5
    isolated = 5
  }
}

variable "subnet_map" {
  description = "A map controlling how many of each subnet-layer should be created."

  default = {
    public   = "3"
    private  = "3"
    isolated = "3"
  }
}


variable "tag_map" {
  description = "A default tag map to be placed on all possible resources created by this module."

  default = {
    Name        = "MyCompany"
    Application = "Mine"
    CostCenter  = "1234"
    Environment = "dev"
  }
}

variable "natgw_tag_map" {
  description = "A default tag map to be placed on all Nat Gateways."

  default = {
    Name        = "MyCompany"
    Application = "Mine"
    CostCenter  = "1234"
    Environment = "dev"
  }
}

variable "inetgw_tag_map" {
  description = "A default tag map to be placed on all INet Gateways."

  default = {
    Name        = "MyCompany"
    Application = "Mine"
    CostCenter  = "1234"
    Environment = "dev"
  }
}

variable "flowlog_tag_map" {
  description = "A default tag map to be placed on all VPC Flow Logs."

  default = {
    Name        = "MyCompany"
    Application = "Mine"
    CostCenter  = "1234"
    Environment = "dev"
  }
}

variable "default_vpc_security_group_tag_map" {
  description = "A default tag map to be placed on the default security group created by this module."

  default = {
    Name        = "VPC Default Security Group"
    Environment = "dev"
    CostCenter  = "1234"
    SecurityInformation = "AWS Rule ID 4.3 Ensure the default security group of every VPC restricts all traffic"
  }
}

variable "enable_flow_logs_s3" {
  description = "A bool determining whether to enable flow-logs for this vpc to an S3 bucket."
  default     = false
}

variable "enable_flow_logs_cloudwatch" {
  description = "A bool determining whether to enable flow-logs for this vpc to CloudWatch Logs."
  default     = false
}

variable "enable_isolated_subnet" {
  description = "A bool determining whether to enable isolated subnets for this vpc."
  default     = false
}

variable "flow_log_bucket" {
  description = "The ARN of the bucket to which flow-logs will be directed. Note: if var.enable_flow_logs is true and this is variable is not changed, a bucket will be created."
  default     = ""
}

variable "flow_log_cloudwatchloggroup_name" {
  description = "The name of the Cloudwatch log group to be created."
  default     = "flowlog"
}


variable "loggroup_retention_in_days" {
  type        = number
  default     = 0 # Default - events in the log group are always retained and never expire
  description = "Number of days to retain ."
}

# AWS Foundational Security Best Practices v1.0.0
# EC2 subnets should not automatically assign public IP addresses
# [EC2.15] This control checks if the assignment of public IPs in Amazon Virtual Private Cloud (VPC) subnets have the MapPublicIpOnLaunch set to FALSE. The control will pass if the flag is set to FALSE. 
# Ref: https://docs.aws.amazon.com/securityhub/latest/userguide/ec2-controls.html#ec2-15
# Note: Should default to false
variable "map_public_ip_on_launch_publicsubnet" {
  description = "A bool determining whether to enable mapping public ips in a public subnet."
  default     = false
}
