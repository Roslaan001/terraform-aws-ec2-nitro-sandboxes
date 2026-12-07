# Terraform AWS EC2 Nitro Sandbox

Terraform module and runnable example for an EC2 host prepared for Nitro Sandbox workloads.

## Status

This module provisions an AL2023 EC2 host with Nitro Enclaves enabled, encrypted root storage, IMDSv2, SSM access, and the Nitro Enclaves CLI. That is the host foundation; the current example does **not** launch or verify a Nitro Sandbox workload with Firecracker yet.

AWS's direct EC2 workflow uses Firecracker to launch the sandbox. See the [EC2 Nitro Sandbox guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/amazon-ec2-nitro-sandboxes.html) and [Firecracker guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/nitro-sandboxes-run-firecracker.html) before using this as an end-to-end sandbox.

## Use the module

The module expects an existing VPC and subnet. See [`examples/ec2`](examples/ec2) for a minimal configuration.

```hcl
module "ec2_sandbox" {
  source = "github.com/Roslaan001/terraform-aws-ec2-nitro-sandboxes"

  instance_name = "sandbox-host"
  environment   = "dev"
  vpc_id        = aws_vpc.sandbox.id
  subnet_id     = aws_subnet.private.id
  instance_type = "c6i.xlarge"
}
```

Run Terraform from `examples/ec2` after configuring AWS credentials. Review the plan before applying; the example provisions billable AWS infrastructure. Destroy the stack when finished.

## Related repositories

- [Reusable EKS workload module](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandbox-workload)
- [EKS Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes)
- [ECS Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes)

These repos share the Nitro Sandbox project, but each module owns its service-specific infrastructure and lifecycle.
