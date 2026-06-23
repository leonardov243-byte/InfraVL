# ============================================
# InfraVL - VPC Configuration
# Infraestructura como código basada en VL-Analytics
# ============================================

# La VPC principal - tu red privada dentro de AWS
resource "aws_vpc" "infravl_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "InfraVL-VPC"
  }
}

# Internet Gateway - la puerta de entrada/salida a internet
resource "aws_internet_gateway" "infravl_igw" {
  vpc_id = aws_vpc.infravl_vpc.id

  tags = {
    Name = "InfraVL-IGW"
  }
}

# Subred pública - aquí vive la EC2 que sí necesita internet
resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.infravl_vpc.id
  cidr_block               = "10.0.1.0/24"
  availability_zone        = "us-east-1a"
  map_public_ip_on_launch  = true

  tags = {
    Name = "InfraVL-Public-Subnet"
  }
}

# Subred privada - aquí vive la base de datos, sin acceso directo a internet
resource "aws_subnet" "private_subnet" {
  vpc_id            = aws_vpc.infravl_vpc.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "InfraVL-Private-Subnet"
  }
}

# Segunda subred privada - RDS necesita al menos 2 AZs para el subnet group
resource "aws_subnet" "private_subnet_2" {
  vpc_id            = aws_vpc.infravl_vpc.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "us-east-1c"

  tags = {
    Name = "InfraVL-Private-Subnet-2"
  }
}

# Tabla de rutas pública - le dice a la subred pública cómo llegar a internet
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.infravl_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.infravl_igw.id
  }

  tags = {
    Name = "InfraVL-Public-RT"
  }
}

# Asociamos la subred pública con su tabla de rutas
resource "aws_route_table_association" "public_rt_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}