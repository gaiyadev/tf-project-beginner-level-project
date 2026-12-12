# Data sources read existing information; they create nothing.

data "aws_availability_zones" "available" {
  state = "available"
}

# Latest Amazon Linux 2023 AMI for the chosen region
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
