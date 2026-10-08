output "aws_account_id" {
  description = "Account to verify before applying the plan."
  value       = data.aws_caller_identity.current.account_id
}

output "aws_region" {
  description = "Region where the lab resources are created."
  value       = var.aws_region
}

output "vpc_id" {
  description = "Lab VPC ID."
  value       = aws_vpc.lab.id
}

output "private_subnet_ids" {
  description = "Private subnet IDs keyed by Availability Zone."
  value       = { for zone, subnet in aws_subnet.private : zone => subnet.id }
}

output "backend_ecr_repository_url" {
  description = "Repository URL for a future backend image push."
  value       = aws_ecr_repository.backend.repository_url
}

output "backend_log_group_name" {
  description = "CloudWatch log group name."
  value       = aws_cloudwatch_log_group.backend.name
}
