# terraform-aws-vpc module  

This repo contains a Terraform module to deploy an AWS VPC.  

[Source Rep](https://github.com/rknechtel/terraform-aws-vpc/)  


Additional documentation to follow.  

Example usage:  

```hcl
locals {

  default_vpc_security_group_tag_map = {
    Name                = "VPC Default Security Group - ${var.environment}"
    Environment         = var.environment
    CostCenter          = var.cost_center
    SecurityInformation = "AWS Rule ID 4.3 Ensure the default security group of every VPC restricts all traffic"
  }

  vpc_tag_map = {
    Name        = "mycompany-${var.environment}"
    Application = "mycompanyVPC-${var.environment}"
    Environment = var.environment
    CostCenter  = var.cost_center
    Terraform   = var.terraform_flag
    Repo        = var.repo
    Branch      = var.environment
  }

  vpc_natgw_tag_map = {
    Name        = "mycompany-${var.environment}-NATGW"
    Application = "mycompanyVPC-${var.environment}"
    Environment = var.environment
    CostCenter  = var.cost_center
    Terraform   = var.terraform_flag
    Repo        = var.repo
    Branch      = var.environment
  }

  vpc_inetgw_tag_map = {
    Name        = "mycompany-${var.environment}-INETGW"
    Application = "mycompanyVPC-${var.environment}"
    Environment = var.environment
    CostCenter  = var.cost_center
    Terraform   = var.terraform_flag
    Repo        = var.repo
    Branch      = var.environment
  }

  vpc_flowlog_tag_map = {
    Name        = "mycompany-${var.environment}-VPCFlowLog"
    Application = "mycompanyVPC-${var.environment}"
    Environment = var.environment
    CostCenter  = var.cost_center
    Terraform   = var.terraform_flag
    Repo        = var.repo
    Branch      = var.environment
  }

}

module "vpc" {
  # source                               = "../terraform-aws-vpc" # Local Development
  source          = "git::https://github.com/rknechtel/terraform-aws-vpc?ref=v0.0.1"
  nat_instances   = var.environment == "prod" ? 3 : 1
  gateway_eip_ids = [] #data.aws_eip.nat_gw[*].id  # <- used to set EIPs that were pre-defined (part #2)
  cidr_block      = var.vpc_cidr
  #Add to VPC blocks for Flow logs:
  enable_flow_logs_s3         = true
  enable_flow_logs_cloudwatch = false
  flow_log_bucket             = aws_s3_bucket.flowlogs_s3bucket.id

  enable_isolated_subnet = false # Note: disables creating the isolated route table
  # To specifiy specific number of subnets (Example):
  subnet_map = {
    public   = "3"
    private  = "3"
    isolated = "0"
  }

  # AWS Foundational Security Best Practices v1.0.0
  # EC2 subnets should not automatically assign public IP addresses
  # [EC2.15] This control checks if the assignment of public IPs in Amazon Virtual Private Cloud (VPC) subnets have the MapPublicIpOnLaunch set to FALSE. The control will pass if the flag is set to FALSE. 
  # Ref: https://docs.aws.amazon.com/securityhub/latest/userguide/ec2-controls.html#ec2-15
  # Note: Was hardcoded to true in the VPC module
  map_public_ip_on_launch_publicsubnet = false

  tag_map                            = local.vpc_tag_map
  natgw_tag_map                      = local.vpc_natgw_tag_map
  inetgw_tag_map                     = local.vpc_inetgw_tag_map
  flowlog_tag_map                    = local.vpc_flowlog_tag_map
  default_vpc_security_group_tag_map = local.default_vpc_security_group_tag_map
}

# Flow Logs S3 Bucket:
resource "aws_s3_bucket" "flowlogs_s3bucket" {
  bucket = "${module.vpc.vpc.id}-vpcflowlogs"

  tags = merge(
    module.default_tags.tags,
    {
      "Name" : "${module.vpc.vpc.id}-vpcflowlogs"
    }
  )
}
```