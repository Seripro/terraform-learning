resource "aws_security_group" "ec2" {
  name = "my-ec2-iac-sg"
  description = "Allow SSH and HTTP/S inbound traffic"
  vpc_id = aws_vpc.vpc.id
}

resource "aws_security_group_rule" "ssh" {
  security_group_id = aws_security_group.ec2.id
  type = "ingress"
  from_port = 22
  to_port = 22
  protocol = "tcp"
  cidr_blocks = ["193.186.4.171/32"]
}

resource "aws_security_group_rule" "http" {
  security_group_id = aws_security_group.ec2.id
  type = "ingress"
  from_port = 80
  to_port = 80
  protocol = "tcp"
  cidr_blocks = ["193.186.4.171/32"]
}

resource "aws_security_group_rule" "https" {
  security_group_id = aws_security_group.ec2.id
  type = "ingress"
  from_port = 443
  to_port = 443
  protocol = "tcp"
  cidr_blocks = ["193.186.4.171/32"]
}

resource "aws_security_group_rule" "outbound" {
  security_group_id = aws_security_group.ec2.id
  type = "egress"
  from_port = 0
  to_port = 0
  protocol = "-1"
  cidr_blocks = ["0.0.0.0/0"]
}

locals {
    public_key_file = "./.key/my-ec2-iac-key.id_rsa.pub"
    private_key_file = "./.key/my-ec2-iac-key.id_rsa"
}

resource "tls_private_key" "keygen" {
  algorithm = "RSA"
  rsa_bits = 4096
}

resource "local_file" "private_key_pem" {
  filename = local.private_key_file
  content = tls_private_key.keygen.private_key_pem
  provisioner "local-exec" {
    command = "chmod 600 ${local.private_key_file}"
  }
}

resource "local_file" "public_key_pem" {
  filename = local.public_key_file
  content = tls_private_key.keygen.public_key_openssh
  provisioner "local-exec" {
    command = "chmod 600 ${local.public_key_file}"
  }
}

resource "aws_key_pair" "key_pair" {
  key_name = "my-ec2-iac-key"
  public_key = tls_private_key.keygen.public_key_openssh
}