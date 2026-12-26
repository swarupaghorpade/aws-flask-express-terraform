
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Find Ubuntu 24.04 AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# VPC
resource "aws_vpc" "app_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "single-ec2-vpc"
  }
}

# Public subnet
resource "aws_subnet" "app_subnet" {
  vpc_id                  = aws_vpc.app_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "single-ec2-public-subnet"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "app_igw" {
  vpc_id = aws_vpc.app_vpc.id

  tags = {
    Name = "single-ec2-igw"
  }
}

# Public route table
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.app_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.app_igw.id
  }

  tags = {
    Name = "single-ec2-public-rt"
  }
}

# Associate route table with subnet
resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.app_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

# Security Group
resource "aws_security_group" "app_sg" {
  name        = "single-ec2-app-sg"
  description = "Allow SSH, HTTP and Jenkins"
  vpc_id      = aws_vpc.app_vpc.id

  # SSH - administrator IP only
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  # HTTP - public Nginx access
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Jenkins - administrator IP only
  ingress {
    description = "Jenkins"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "single-ec2-app-sg"
  }
}

# EC2 Instance
resource "aws_instance" "fullstack" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  subnet_id                   = aws_subnet.app_subnet.id
  associate_public_ip_address = true

  vpc_security_group_ids = [
    aws_security_group.app_sg.id
  ]

  user_data = templatefile("${path.module}/user-data.sh", {
    flask_app_b64 = filebase64(
      "${path.module}/../flask-backend/app.py"
    )

    flask_requirements_b64 = filebase64(
      "${path.module}/../flask-backend/requirements.txt"
    )

    express_app_b64 = filebase64(
      "${path.module}/../express-frontend/app.js"
    )

    express_package_b64 = filebase64(
      "${path.module}/../express-frontend/package.json"
    )
  })

  user_data_replace_on_change = true

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required"
  }

  depends_on = [
    aws_route_table_association.public_assoc
  ]

  tags = {
    Name = "Flask-Express-Jenkins-EC2"
  }
}

# Outputs
output "instance_public_ip" {
  description = "Public IP address of EC2"
  value       = aws_instance.fullstack.public_ip
}

output "instance_public_dns" {
  description = "Public DNS of EC2"
  value       = aws_instance.fullstack.public_dns
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.fullstack.id
}

output "flask_url" {
  value = "http://${aws_instance.fullstack.public_ip}:80/api"
}

output "express_url" {
  value = "http://${aws_instance.fullstack.public_ip}:80/"
}

output "jenkins_url" {
  value = "http://${aws_instance.fullstack.public_ip}:8080"
}
