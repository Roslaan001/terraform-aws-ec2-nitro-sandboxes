variable "instance_name" {
  description = "Name tag and resource prefix for the EC2 Nitro Sandbox parent host."
  type        = string
  default     = "nitro-sandbox-host"
}

variable "environment" {
  description = "Environment label applied to resources."
  type        = string
  default     = "dev"
}

variable "vpc_id" {
  description = "VPC where the parent host will run."
  type        = string
}

variable "subnet_id" {
  description = "Subnet with HTTPS egress to SSM, package repositories, and GitHub releases."
  type        = string
}

variable "ami_id" {
  description = "Optional pre-built Nitro Sandbox parent AMI ID (for example from aws-ec2-nitro-sandbox-ami). When set, skips the stock AL2023 lookup and first-boot user_data bootstrap."
  type        = string
  default     = null

  validation {
    condition     = var.ami_id == null || can(regex("^ami-[0-9a-f]{8,17}$", var.ami_id))
    error_message = "ami_id must be null or a valid EC2 AMI ID (ami-...)."
  }
}

variable "instance_type" {
  description = "Nitro Sandbox-capable x86_64 or arm64 (Graviton) instance type, xlarge or larger."
  type        = string
  default     = "m6i.xlarge"

  validation {
    condition = anytrue([
      for family in [
        "c5", "c5a", "c5ad", "c5d", "c5n",
        "c6a", "c6g", "c6gd", "c6gn", "c6i", "c6id", "c6in",
        "c7a", "c7g", "c7gd", "c7gn", "c7i", "c7i-flex",
        "c8a", "c8g", "c8gd", "c8gn", "c8i",
        "m5", "m5a", "m5ad", "m5d", "m5dn", "m5n", "m5zn",
        "m6a", "m6g", "m6gd", "m6i", "m6id", "m6idn", "m6in",
        "m7a", "m7g", "m7gd", "m7i", "m7i-flex",
        "m8a", "m8g", "m8gd", "m8i",
        "r5", "r5a", "r5ad", "r5b", "r5d", "r5dn", "r5n",
        "r6a", "r6g", "r6gd", "r6i", "r6id", "r6idn", "r6in",
        "r7a", "r7g", "r7gd", "r7i", "r7iz",
        "r8a", "r8g", "r8gd", "r8i"
      ] : startswith(var.instance_type, "${family}.")
    ]) && can(regex("\\.(xlarge|[2-9][0-9]*xlarge|1[0-9]+xlarge)$", var.instance_type))
    error_message = "instance_type must be a supported Nitro Sandbox family (x86_64 or Graviton arm64) and size xlarge or larger."
  }
}

variable "associate_public_ip_address" {
  description = "Assign a public IP when the subnet has an internet-gateway route. Keep inbound security-group rules closed."
  type        = bool
  default     = false
}

variable "memory_pool_gib" {
  description = "Parent-instance memory reserved at boot for Nitro Sandboxes."
  type        = number
  default     = 4

  validation {
    condition     = var.memory_pool_gib >= 1 && var.memory_pool_gib <= 16 && floor(var.memory_pool_gib) == var.memory_pool_gib
    error_message = "memory_pool_gib must be a whole number between 1 and 16."
  }
}

variable "firecracker_version" {
  description = "Firecracker release version to install; Nitro Sandbox support requires version 1.18.0 or later."
  type        = string
  default     = "1.18.0"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.firecracker_version))
    error_message = "firecracker_version must be a semantic version such as 1.18.0."
  }
}

variable "root_volume_size" {
  description = "Encrypted root EBS volume size in GiB."
  type        = number
  default     = 50

  validation {
    condition     = var.root_volume_size >= 30 && var.root_volume_size <= 500
    error_message = "root_volume_size must be between 30 and 500 GiB."
  }
}

variable "tags" {
  description = "Tags applied to supported EC2 and IAM resources."
  type        = map(string)
  default     = {}
}
