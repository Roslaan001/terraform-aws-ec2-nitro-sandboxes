terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Example   = "ec2-nitro-host"
      Project   = "terraform-aws-nitro-sandbox"
      ManagedBy = "Terraform"
    }
  }
}

variable "aws_region" {
  description = "AWS region for the example."
  type        = string
  default     = "us-east-1"
}

variable "instance_name" {
  description = "Unique name for the EC2 parent host."
  type        = string
  default     = "nitro-sandbox-ec2-demo"
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "ec2_vpc" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "ec2-sandbox-vpc"
  }
}

resource "aws_internet_gateway" "ec2_vpc" {
  vpc_id = aws_vpc.ec2_vpc.id
}

resource "aws_subnet" "ec2_public" {
  vpc_id                  = aws_vpc.ec2_vpc.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "ec2-sandbox-public"
  }
}

resource "aws_route_table" "ec2_public" {
  vpc_id = aws_vpc.ec2_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.ec2_vpc.id
  }
}

resource "aws_route_table_association" "ec2_public" {
  subnet_id      = aws_subnet.ec2_public.id
  route_table_id = aws_route_table.ec2_public.id
}

module "ec2_sandbox" {
  source = "../../"

  instance_name               = var.instance_name
  environment                 = "dev"
  vpc_id                      = aws_vpc.ec2_vpc.id
  subnet_id                   = aws_subnet.ec2_public.id
  instance_type               = "m6i.xlarge"
  associate_public_ip_address = true
  memory_pool_gib             = 4
}

output "instance_id" {
  value = module.ec2_sandbox.instance_id
}

output "nitro_enclaves_enabled" {
  value = module.ec2_sandbox.nitro_enclaves_enabled
}

output "ssm_connect_command" {
  value = module.ec2_sandbox.ssm_connect_command
}

output "firecracker_version" {
  value = module.ec2_sandbox.firecracker_version
}

output "memory_pool_gib" {
  value = module.ec2_sandbox.memory_pool_gib
}
