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