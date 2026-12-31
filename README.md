# Terraform AWS EC2 Nitro Sandboxes

Terraform module for preparing an EC2 parent instance to launch AWS Nitro Sandboxes directly with Firecracker.

## What it creates

- AL2023 with the Nitro Sandbox-capable 6.18 kernel line
- An EC2 instance with Nitro Enclaves enabled, IMDSv2 required, and encrypted gp3 root storage
- Nitro Enclaves tooling and Firecracker 1.18.0 by default
- A persistent boot-time memory pool for Nitro Sandbox guests
- An SSM instance role and security group with no inbound rules

The module prepares the parent host. You provide the guest kernel, root filesystem or EFI image, Firecracker configuration, device backends, and workload lifecycle. AWS's [Firecracker guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/nitro-sandboxes-run-firecracker.html) documents those requirements and how to launch a Nitro Sandbox.

## Use the module

```hcl
module "ec2_sandbox" {
  source  = "Roslaan001/ec2-nitro-sandboxes/aws"
  version = "0.1.3"

  instance_name               = "sandbox-host"
  vpc_id                      = aws_vpc.sandbox.id
  subnet_id                   = aws_subnet.private.id
  instance_type               = "m6i.xlarge"
  memory_pool_gib             = 4
  associate_public_ip_address = false
}
```

The subnet must provide HTTPS access to Systems Manager, Amazon Linux repositories, and GitHub release assets when bootstrapping from stock AL2023. To skip first-boot provisioning and reboot, pass a pre-built regional AMI from [aws-ec2-nitro-sandbox-ami](https://github.com/Roslaan001/aws-ec2-nitro-sandbox-ami) in `ami_id`. Use VPC endpoints or a NAT path for private subnets. The included example uses a public subnet and assigns a public IP while keeping inbound traffic blocked.

## Run the example

Run Terraform from [`examples/ec2`](examples/ec2) after configuring AWS credentials. It creates a VPC, public subnet, internet gateway, and one EC2 parent host. The EC2 instance is billable; destroy the stack after validation.

```shell
terraform init
terraform plan
terraform apply
terraform output -raw ssm_connect_command
terraform destroy
```

After the first boot, the instance reboots once to activate the reserved memory pool. Wait for SSM to report the instance online, then verify `firecracker --version`, `uname -r`, and the reserved pool in `dmesg` before launching a guest.

## Requirements

| Name | Version |
| --- | --- |
| `terraform` | `>= 1.6.0` |
| `aws` | `>= 6.0.0` |

## Providers

| Name | Version |
| --- | --- |
| `aws` | `>= 6.0.0` |

## Inputs

| Name | Description | Type | Default | Required |
| --- | --- | --- | --- | :---: |
| `vpc_id` | VPC where the parent host will run | `string` | n/a | yes |
| `subnet_id` | Subnet with HTTPS egress to SSM, package repositories, and GitHub releases | `string` | n/a | yes |
| `instance_name` | Name tag and resource prefix for the EC2 Nitro Sandbox parent host | `string` | `"nitro-sandbox-host"` | no |
| `environment` | Environment label applied to resources | `string` | `"dev"` | no |
| `ami_id` | Optional pre-built Nitro Sandbox parent AMI ID (skips stock AL2023 lookup and first-boot bootstrap when set) | `string` | `null` | no |
| `instance_type` | Nitro Sandbox-capable `x86_64` or `arm64` (Graviton) instance type, `xlarge` or larger | `string` | `"m6i.xlarge"` | no |
| `associate_public_ip_address` | Assign a public IP when the subnet has an internet-gateway route | `bool` | `false` | no |
| `memory_pool_gib` | Parent-instance memory reserved at boot for Nitro Sandboxes (`1`–`16`) | `number` | `4` | no |
| `firecracker_version` | Firecracker release version to install. The stock bootstrap verifies the SHA-256 checksum for `1.18.0`; later versions are not checksum-verified by this module version. | `string` | `"1.18.0"` | no |
| `root_volume_size` | Encrypted root EBS volume size in GiB (`30`–`500`) | `number` | `50` | no |
| `tags` | Tags applied to supported EC2 and IAM resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| --- | --- |
| `instance_id` | ID of the EC2 Nitro Sandbox parent instance |
| `instance_arn` | ARN of the EC2 Nitro Sandbox parent instance |
| `private_ip` | Private IP address of the parent instance |
| `security_group_id` | Security group ID (no inbound rules configured) |
| `iam_role_arn` | IAM role attached to the instance profile for Systems Manager access |
| `nitro_enclaves_enabled` | Whether Nitro Enclaves hardware support is enabled on the instance |
| `firecracker_version` | Firecracker version installed by the parent host bootstrap (`null` when `ami_id` is set) |
| `memory_pool_gib` | GiB reserved at boot for Nitro Sandbox guests by the parent host bootstrap (`null` when `ami_id` is set) |
| `ssm_connect_command` | AWS CLI command to open a Systems Manager session to the parent instance |

## Related repositories

- [EC2 Nitro Sandbox parent AMI](https://github.com/Roslaan001/aws-ec2-nitro-sandbox-ami)
- [EKS Nitro Sandbox cluster and workload modules](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes)
- [ECS Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes)

## License

Apache 2.0. See [LICENSE](LICENSE) for details.
