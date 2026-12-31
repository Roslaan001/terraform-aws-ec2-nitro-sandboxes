mock_provider "aws" {
  mock_data "aws_ssm_parameter" {
    defaults = {
      value = "ami-0123456789abcdef0"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_region" {
    defaults = {
      name   = "us-east-1"
      region = "us-east-1"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn  = "arn:aws:iam::123456789012:role/mock"
      name = "mock"
    }
  }
}

run "host_is_configured_for_nitro_sandbox_boot" {
  command = apply

  variables {
    instance_name               = "nitro-test"
    vpc_id                      = "vpc-12345678"
    subnet_id                   = "subnet-12345678"
    instance_type               = "m6i.xlarge"
    associate_public_ip_address = true
    memory_pool_gib             = 4
    firecracker_version         = "1.18.0"
  }

  assert {
    condition     = aws_instance.nitro_host.enclave_options[0].enabled == true
    error_message = "Nitro Enclaves hardware support must be enabled on the parent instance."
  }

  assert {
    condition     = aws_instance.nitro_host.ami == "ami-0123456789abcdef0" && strcontains(aws_instance.nitro_host.user_data, "nitro_enclaves.mempool=4G@0")
    error_message = "The parent instance must use the kernel 6.18 AL2023 AMI and reserve the configured memory pool at boot."
  }

  assert {
    condition     = strcontains(aws_instance.nitro_host.user_data, "firecracker-v$${firecracker_version}") && strcontains(aws_instance.nitro_host.user_data, "nitro-enclaves-cli")
    error_message = "The bootstrap must install the Nitro Enclaves driver tooling and Firecracker."
  }

  assert {
    condition     = length(aws_security_group.nitro_host.ingress) == 0 && aws_instance.nitro_host.metadata_options[0].http_tokens == "required"
    error_message = "The host must have no inbound rules and require IMDSv2."
  }
}

run "prebuilt_ami_skips_bootstrap_userdata" {
  command = apply

  variables {
    instance_name = "nitro-prebuilt"
    vpc_id        = "vpc-12345678"
    subnet_id     = "subnet-12345678"
    instance_type = "m8i.xlarge"
    ami_id        = "ami-0c7701b4a14d1bea7"
  }

  assert {
    condition     = aws_instance.nitro_host.ami == "ami-0c7701b4a14d1bea7" && length(data.aws_ssm_parameter.al2023_kernel_618) == 0 && aws_instance.nitro_host.user_data == null
    error_message = "Providing a pre-built ami_id must skip the stock AL2023 lookup and user_data bootstrap."
  }

  assert {
    condition     = output.firecracker_version == null && output.memory_pool_gib == null
    error_message = "Bootstrap outputs must be null when a pre-built ami_id skips bootstrap."
  }
}

run "graviton_arm64_instance_selects_arm64_al2023" {
  command = apply

  variables {
    instance_name = "nitro-arm64"
    vpc_id        = "vpc-12345678"
    subnet_id     = "subnet-12345678"
    instance_type = "m8g.xlarge"
  }

  assert {
    condition     = data.aws_ssm_parameter.al2023_kernel_618[0].name == "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.18-arm64"
    error_message = "Graviton instances must resolve the arm64 AL2023 kernel 6.18 AMI parameter."
  }

  assert {
    condition     = strcontains(aws_instance.nitro_host.user_data, "sha256sum -c -")
    error_message = "Default Firecracker 1.18.0 bootstrap must verify the archive SHA-256 checksum."
  }
}
