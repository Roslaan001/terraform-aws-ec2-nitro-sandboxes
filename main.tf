data "aws_partition" "current" {}
data "aws_region" "current" {}

locals {
  is_arm64 = can(regex("^[a-z]+[0-9]+g[a-z]*\\.", var.instance_type))
  ssm_arch = local.is_arm64 ? "arm64" : "x86_64"
}

data "aws_ssm_parameter" "al2023_kernel_618" {
  count = var.ami_id == null ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.18-${local.ssm_arch}"
}

resource "aws_security_group" "nitro_host" {
  name_prefix = "${var.instance_name}-sg-"
  description = "EC2 Nitro Sandbox parent host; no inbound rules"
  vpc_id      = var.vpc_id

  egress {
    description = "HTTPS for SSM, package repositories, and Firecracker download"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Environment = var.environment, Name = "${var.instance_name}-sg" })
}

resource "aws_iam_role" "nitro_host" {
  name_prefix = "${var.instance_name}-role-"
  description = "SSM management role for the EC2 Nitro Sandbox parent host"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.nitro_host.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "nitro_host" {
  name_prefix = "${var.instance_name}-profile-"
  role        = aws_iam_role.nitro_host.name
  tags        = var.tags
}

resource "aws_instance" "nitro_host" {
  ami                         = var.ami_id != null ? var.ami_id : data.aws_ssm_parameter.al2023_kernel_618[0].value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.nitro_host.id]
  iam_instance_profile        = aws_iam_instance_profile.nitro_host.name
  associate_public_ip_address = var.associate_public_ip_address

  enclave_options {
    enabled = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    encrypted   = true
    volume_size = var.root_volume_size
    volume_type = "gp3"
  }

  user_data = var.ami_id != null ? null : <<-USERDATA
    #!/bin/bash
    set -euo pipefail
    exec > >(tee -a /var/log/nitro-sandbox-bootstrap.log) 2>&1

    # Amazon Linux 2023 includes curl-minimal, which conflicts with the full curl package.
    dnf install -y aws-nitro-enclaves-cli kernel6.18 tar gzip
    install -d -m 0755 /usr/local/bin

    firecracker_version="${var.firecracker_version}"
    architecture="$(uname -m)"
    archive="/tmp/firecracker.tgz"
    release_url="https://github.com/firecracker-microvm/firecracker/releases/download/v$${firecracker_version}/firecracker-v$${firecracker_version}-$${architecture}.tgz"
    curl --fail --location --silent --show-error "$${release_url}" --output "$${archive}"
    if [[ "$${firecracker_version}" == "1.18.0" ]]; then
      if [[ "$${architecture}" == "aarch64" ]]; then
        expected_sha256="2a6130ff0338901ff9d7fbd73ce046c6b1c6123889dc84a34d678aa53bd0c0c2"
      else
        expected_sha256="1ac8eec866dd5eea14efecf6323e22b23eea24054545338a5b34bc5bca6623cd"
      fi
      echo "$${expected_sha256}  $${archive}" | sha256sum -c -
    fi
    tar -xzf "$${archive}" -C /tmp
    install -m 0755 "/tmp/release-v$${firecracker_version}-$${architecture}/firecracker-v$${firecracker_version}-$${architecture}" /usr/local/bin/firecracker
    firecracker --version

    installed_kernel="$(rpm -q --qf '%%{VERSION}-%%{RELEASE}' kernel6.18)"
    if [[ "$(printf '%s\n' '6.18.51-120.162.amzn2023' "$${installed_kernel}" | sort -V | head -n1)" != "6.18.51-120.162.amzn2023" ]]; then
      echo "kernel6.18 $${installed_kernel} is older than the Nitro Sandbox minimum" >&2
      exit 1
    fi

    if ! grep -q 'nitro_enclaves.mempool=' /proc/cmdline; then
      grubby --update-kernel=ALL --args="nitro_enclaves.mempool=${var.memory_pool_gib}G@0"
      sync
      systemctl reboot
    fi
  USERDATA

  user_data_replace_on_change = true

  tags = merge(var.tags, {
    Environment                   = var.environment
    Name                          = var.instance_name
    "sandbox.aws.amazon.com/type" = "nitro-sandbox-parent"
  })
}
