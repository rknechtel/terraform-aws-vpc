output "vpc" {
  description = "The VPC created by this module"
  value       = aws_vpc.main
}

output "s3_bucket_flow_logs" {
  description = "The s3 bucket created by this module when flow-logs are enabled and a bucket-arn is not otherwise provided"
  value       = aws_s3_bucket.flow_logs[*]
}

output "cloudwatch_flow_logs" {
  description = "The Cloudwatch Log Group created by this module when Cloudwatch flow-logs are enabled"
  value       = aws_cloudwatch_log_group.flow_logs_cloudwatch_loggroup[*].arn
}

output "flow_log_s3" {
  description = "The flow-log object created by this module when enabled"
  value       = aws_flow_log.flow_logs_s3[*]
}

output "flow_log_cloudwatch" {
  description = "The flow-log object created by this module when enabled"
  value       = aws_flow_log.flow_logs_cloudwatch[*]
}

output "subnets" {
  description = "The subnets created by this module split by layer"
  value = {
    public   = aws_subnet.public[*]
    private  = aws_subnet.private[*]
    isolated = aws_subnet.isolated[*]
  }
}

output "route_tables" {
  description = "The route tables created by this module split by layer"
  value = {
    public   = aws_route_table.public[*]
    private  = aws_route_table.private[*]
    isolated = aws_route_table.isolated[*]
  }
}

output "route_table_associations" {
  description = "The route-table-assocations linking up subnets to their respective tables"
  value = {
    public   = aws_route_table_association.public[*]
    private  = aws_route_table_association.private[*]
    isolated = aws_route_table_association.isolated[*]
  }
}

output "internet_gateway" {
  description = "The internet gateway created by this module"
  value       = aws_internet_gateway.main
}

output "eip_nat_gateway" {
  description = "The elastic IP addresses created by this module for use on nat-gateways"
  value       = aws_eip.nat[*]
}

output "nat_gateway" {
  description = "The nat-gateways created by this module"
  value       = aws_nat_gateway.main[*]
}

output "default_security_group" {
  description = "The ID of the default Security Group created by this module"
  value       = aws_default_security_group.default
}
