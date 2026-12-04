# Indica las subnets en las que RDS puede ubicarse.
resource "aws_db_subnet_group" "postgres" {
  name       = "${var.name}-subnets"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name = "${var.name}-subnets"
  }
}

# Permite conexiones a PostgreSQL desde los pods autorizados.
resource "aws_security_group" "postgres" {
  name        = "${var.name}-sg"
  description = "Acceso a PostgreSQL desde Tero"
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL desde los pods"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [var.client_security_group_id]
  }

  tags = {
    Name = "${var.name}-sg"
  }
}

# Instancia PostgreSQL administrada por RDS.
resource "aws_db_instance" "postgres" {
  identifier = var.name

  engine         = "postgres"
  engine_version = "16"
  instance_class = "db.t3.micro"

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  # Base inicial. Las otras se crearán en un paso posterior.
  db_name  = "catalogdb"
  username = "retail_user"

  # AWS administra la contraseña principal en Secrets Manager.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.postgres.name
  vpc_security_group_ids = [aws_security_group.postgres.id]

  publicly_accessible = false

  # Configuración inicial de backups para evaluar en el lab.
  backup_retention_period = 7

  # Al destruir RDS, solicita crear un snapshot final.
  skip_final_snapshot       = false
  final_snapshot_identifier = "${var.name}-final"

  tags = {
    Name = var.name
  }
}