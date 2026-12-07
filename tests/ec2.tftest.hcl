mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_ami" {
    defaults = {
      id = "ami-0123456789abcdef0"
    }
  }
}

variables {
  instance_name = "nitro-test-host"
  environment   = "test"
  vpc_id        = "vpc-0123456789abcdef0"
  subnet_id     = "subnet-0123456789abcdef0"
}

run "host_has_enclave_and_instance_security_settings" {
  command = apply

  assert {
    condition     = aws_instance.nitro_host.enclave_options[0].enabled == true
    error_message = "The host must enable Nitro Enclaves, which Nitro Sandboxes depend on."
  }

  assert {
    condition     = aws_instance.nitro_host.metadata_options[0].http_tokens == "required"
    error_message = "The host must require IMDSv2 tokens."
  }

  assert {
    condition     = aws_instance.nitro_host.root_block_device[0].encrypted == true
    error_message = "The host root volume must be encrypted."
  }

  assert {
    condition     = length(aws_security_group.nitro_host.ingress) == 0
    error_message = "The host security group must not expose inbound ports."
  }
}
