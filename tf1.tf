#configuracion basica de terraform
terraform {
  required_version = ">= 1.8.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# configuracion del proveedor
provider "aws" {
  region = "us-east-1"
}

data "aws_vpc" "default" {
  default = true
}

# grupo de seguridad para la instancia EC2
resource "aws_security_group" "web_sg" {
  name        = "terraform_web_sg"
  description = "SG para SSH y HTTP"
  vpc_id      = data.aws_vpc.default.id
}

# regla de entrada SSH (Sintaxis antigua)
resource "aws_security_group_rule" "ssh" {
  type              = "ingress"
  security_group_id = aws_security_group.web_sg.id
  description       = "Permitir SSH"

  from_port   = 22
  to_port     = 22
  protocol    = "tcp"
  cidr_blocks = ["0.0.0.0/0"]
}

# regla de entrada HTTP (Sintaxis antigua)
resource "aws_security_group_rule" "http" {
  type              = "ingress"
  security_group_id = aws_security_group.web_sg.id
  description       = "Permitir HTTP"

  from_port   = 80
  to_port     = 80
  protocol    = "tcp"
  cidr_blocks = ["0.0.0.0/0"]
}

# regla de salida a Internet (Sintaxis antigua)
resource "aws_security_group_rule" "internet" {
  type              = "egress"
  security_group_id = aws_security_group.web_sg.id
  description       = "Permitir salida a Internet"

  from_port   = 0
  to_port     = 0
  protocol    = "-1"
  cidr_blocks = ["0.0.0.0/0"]
}


# configuracion de la instancia EC2
resource "aws_instance" "servidor_web" {
  ami                         = "ami-01edba92f9036f76e"
  instance_type               = "t3.micro"
  key_name                    = "par-claves"
  associate_public_ip_address = true

  vpc_security_group_ids = [
    aws_security_group.web_sg.id
  ]

  tags = {
    Name = "Mi Servidor Web"
  }
}

output "instancia_id" {
  value = aws_instance.servidor_web.id
}

output "ip_publica" {
  value = aws_instance.servidor_web.public_ip
}

# 1. Grupo de subredes para la base de datos (Usa las subredes por defecto de tu VPC)
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "aws_db_subnet_group" "rds_subnet_group" {
  name       = "rds-main-subnet-group"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    Name = "Mi RDS Subnet Group"
  }
}

# 2. Grupo de seguridad exclusivo para la base de datos RDS
resource "aws_security_group" "rds_sg" {
  name        = "terraform_rds_sg"
  description = "SG para la base de datos Postgres"
  vpc_id      = data.aws_vpc.default.id
}

# Regla para permitir tráfico Postgres (5432) SOLO desde tu instancia EC2 (Sintaxis antigua)
resource "aws_security_group_rule" "postgres_from_ec2" {
  type              = "ingress"
  security_group_id = aws_security_group.rds_sg.id
  description       = "Permitir Postgres desde la EC2"

  from_port                = 5432
  to_port                  = 5432
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.web_sg.id # Vinculación segura antigua
}

# 3. Configuración de la instancia RDS PostgreSQL
resource "aws_db_instance" "postgres" {
  identifier           = "mi-rds-postgres"
  allocated_storage    = 20
  max_allocated_storage = 100
  engine               = "postgres"
  
  # CAMBIA ESTA LÍNEA: Deja solo el número 16 sin el .1
  engine_version       = "16" 
  
  instance_class       = "db.t4g.micro"
  
  db_name              = "mi_base_datos"
  username             = "db_admin"
  password             = "PasswordSeguro123*"
  
  db_subnet_group_name   = aws_db_subnet_group.rds_subnet_group.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  
  skip_final_snapshot  = true
  publicly_accessible  = false
}

# Output para conocer el punto de enlace de la base de datos
output "rds_endpoint" {
  value = aws_db_instance.postgres.endpoint
}
