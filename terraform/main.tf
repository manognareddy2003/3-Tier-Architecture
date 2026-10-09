terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1"
}

resource "local_file" "lab_note" {
  filename = "${path.module}/terraform-lab.txt"
  content  = "This file was created by Terraform."
}

resource "aws_vpc" "claims_lab" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "claims-terraform-lab-vpc"
    Environment = "lab"
  }
}

resource "aws_subnet" "claims_lab" {
  vpc_id                  = aws_vpc.claims_lab.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = false

  tags = {
    Name        = "claims-terraform-lab-subnet"
    Environment = "lab"
  }
}

output "created_file" {
  value = local_file.lab_note.filename
}

output "vpc_id" {
  value = aws_vpc.claims_lab.id
}

output "subnet_id" {
  value = aws_subnet.claims_lab.id
}