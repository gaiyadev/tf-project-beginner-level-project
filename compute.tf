# Uploads your public key; the private key never leaves your machine
resource "aws_key_pair" "main" {
  key_name   = "${var.project_name}-key"
  public_key = file(pathexpand(var.public_key_path))
}

resource "aws_instance" "web" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]
  key_name               = aws_key_pair.main.key_name

  # Runs once on first boot
  user_data = <<-EOT
    #!/bin/bash
    dnf install -y nginx
    echo "<h1>Hello from ${var.project_name}, provisioned by Terraform</h1>" > /usr/share/nginx/html/index.html
    systemctl enable --now nginx
  EOT

  # Require IMDSv2
  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    encrypted   = true
  }

  # Don't replace the server just because Amazon published a newer AMI
  lifecycle {
    ignore_changes = [ami]
  }

  # The boot script needs a working route to the internet
  depends_on = [
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.web_all,
  ]

  tags = { Name = "${var.project_name}-web" }
}
