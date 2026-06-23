# ============================================
# InfraVL - RDS Configuration
# La base de datos de VL-Analytics
# ============================================

# Subnet Group - le dice a RDS en cuales subredes privadas puede vivir
resource "aws_db_subnet_group" "vl_db_subnet_group" {
  name       = "infravl-db-subnet-group"
  subnet_ids = [aws_subnet.private_subnet.id, aws_subnet.private_subnet_2.id]

  tags = {
    Name = "InfraVL-DB-Subnet-Group"
  }
}

# Security Group - el firewall de la base de datos
# Solo permite conexiones desde la EC2 (vl_sg), nadie mas puede entrar
resource "aws_security_group" "vl_db_sg" {
  name        = "infravl-db-sg"
  description = "Solo permite acceso desde el servidor de la API"
  vpc_id      = aws_vpc.infravl_vpc.id

  ingress {
    description     = "MySQL desde la API"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.vl_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "InfraVL-DB-SG"
  }
}

# La base de datos en si
resource "aws_db_instance" "vl_database" {
  identifier             = "infravl-db"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = "vlanalytics"
  username               = "admin"
  password               = var.db_password
  db_subnet_group_name   = aws_db_subnet_group.vl_db_subnet_group.name
  vpc_security_group_ids = [aws_security_group.vl_db_sg.id]
  skip_final_snapshot    = true
  publicly_accessible    = false

  tags = {
    Name = "InfraVL-Database"
  }
}

# Variable para la contrasena - NUNCA se escribe directo en el codigo
variable "db_password" {
  description = "Contrasena de la base de datos"
  type        = string
  sensitive   = true
}