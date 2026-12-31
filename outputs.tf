output "instance_id" {
  description = "ID of the EC2 Nitro Sandbox parent instance."
  value       = aws_instance.nitro_host.id
}

output "instance_arn" {
  description = "ARN of the EC2 Nitro Sandbox parent instance."
  value       = aws_instance.nitro_host.arn
}

output "private_ip" {
  description = "Private IP address of the parent instance."
  value       = aws_instance.nitro_host.private_ip
}

output "security_group_id" {
  description = "Security group ID; no inbound rules are configured."
  value       = aws_security_group.nitro_host.id
}

output "iam_role_arn" {
  description = "IAM role attached to the instance profile for Systems Manager access."
  value       = aws_iam_role.nitro_host.arn
}

output "nitro_enclaves_enabled" {
  description = "True because Nitro Enclaves hardware support is enabled for Nitro Sandbox hosting."
  value       = aws_instance.nitro_host.enclave_options[0].enabled
}

output "firecracker_version" {
  description = "Firecracker version installed by the parent host bootstrap (null when a pre-built ami_id is supplied)."
  value       = var.ami_id != null ? null : var.firecracker_version
}

output "memory_pool_gib" {
  description = "GiB reserved at boot for Nitro Sandbox guests by the parent host bootstrap (null when a pre-built ami_id is supplied)."
  value       = var.ami_id != null ? null : var.memory_pool_gib
}

output "ssm_connect_command" {
  description = "AWS CLI command to open a Systems Manager session to the parent instance."
  value       = "aws ssm start-session --target ${aws_instance.nitro_host.id} --region ${data.aws_region.current.region}"
}
