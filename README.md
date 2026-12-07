# Terraform AWS EC2 Nitro Sandboxes

Terraform module for preparing an EC2 parent instance to launch AWS Nitro Sandboxes directly with Firecracker.

## What it creates

- AL2023 with the Nitro Sandbox-capable 6.18 kernel line
- An EC2 instance with Nitro Enclaves enabled, IMDSv2 required, and encrypted gp3 root storage
- Nitro Enclaves tooling and Firecracker 1.18.0 or later
- A persistent boot-time memory pool for Nitro Sandbox guests
- An SSM instance role and security group with no inbound rules

The module prepares the parent host. You provide the guest kernel, root filesystem or EFI image, Firecracker configuration, device backends, and workload lifecycle. AWS's [Firecracker guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/nitro-sandboxes-run-firecracker.html) documents those requirements and how to launch a Nitro Sandbox.

## Use the module

```hcl
module "ec2_sandbox" {
  source = "github.com/Roslaan001/terraform-aws-ec2-nitro-sandboxes"

  instance_name               = "sandbox-host"
  vpc_id                      = aws_vpc.sandbox.id
  subnet_id                   = aws_subnet.private.id
  instance_type               = "m6i.xlarge"
  memory_pool_gib             = 4
  associate_public_ip_address = false
}
```

The subnet must provide HTTPS access to Systems Manager, Amazon Linux repositories, and GitHub release assets. Use VPC endpoints or a NAT path for private subnets. The included example uses a public subnet and assigns a public IP while keeping inbound traffic blocked.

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

## Related repositories

- [Reusable EKS workload module](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandbox-workload)
- [EKS Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes)
- [ECS Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes)
