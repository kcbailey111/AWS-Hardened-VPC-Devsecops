output "vpc_id" {
  description = "ID of the hardened multi-tier VPC"
  value       = aws_vpc.main.id
}

output "private_subnet_ids" {
  description = "IDs of the isolated private subnets"
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "private_instance_id" {
  description = "Instance ID for SSM Session Manager access"
  value       = aws_instance.private_app.id
}

output "cloudtrail_bucket_name" {
  description = "Encrypted S3 bucket receiving CloudTrail logs"
  value       = aws_s3_bucket.cloudtrail_logs.id
}