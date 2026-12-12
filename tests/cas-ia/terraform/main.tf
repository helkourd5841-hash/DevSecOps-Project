# Proposition à relire ; variables à fournir par le Cloud ;
# le réseau et l'AMI doivent être compatibles ; application non installée.

terraform {
  required_version = ">= 1.5, < 2.0"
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

variable "aws_region" {
  type    = string
  default = "eu-west-3"
}

variable "app_port" {
  type    = number
  default = 5000
  validation {
    condition     = var.app_port >= 1024 && var.app_port <= 65535 && floor(var.app_port) == var.app_port
    error_message = "La variable app_port doit être un entier compris entre 1024 et 65535."
  }
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "ami_id" {
  type        = string
  description = "Identifiant de l'AMI AWS à utiliser pour l'instance EC2."
}

variable "vpc_id" {
  type        = string
  description = "Identifiant du VPC existant où créer le groupe de sécurité."
}

variable "subnet_id" {
  type        = string
  description = "Identifiant du sous-réseau existant où déployer l'instance EC2."
}

variable "allowed_cidr" {
  type        = string
  description = "Bloc CIDR IPv4 autorisé à accéder au port applicatif."
  validation {
    condition     = can(cidrnetmask(var.allowed_cidr)) && var.allowed_cidr != "0.0.0.0/0" && tonumber(split("/", var.allowed_cidr)[1]) > 0
    error_message = "La variable allowed_cidr doit être un bloc CIDR IPv4 valide, avec un préfixe supérieur à zéro, et 0.0.0.0/0 est interdit."
  }
}

resource "aws_security_group" "app" {
  name        = "pfs-devsecops-app-sg"
  description = "Groupe de securite pour l'application Flask"
  vpc_id      = var.vpc_id

  ingress {
    description = "Acces restreint au port applicatif Flask"
    from_port   = var.app_port
    to_port     = var.app_port
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  egress {
    description = "Sortie HTTPS autorisee"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project = "pfs-devsecops"
  }
}

resource "aws_instance" "app" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = false

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted = true
  }

  tags = {
    Project = "pfs-devsecops"
  }
}

output "instance_id" {
  value = aws_instance.app.id
}

output "private_ip" {
  value = aws_instance.app.private_ip
}