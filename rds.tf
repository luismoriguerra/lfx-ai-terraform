# -----------------------------------------------------------------------------
# DB Subnet Group
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  name       = "${local.prefix}-db-subnet"
  subnet_ids = aws_subnet.private[*].id

  tags = { Name = "${local.prefix}-db-subnet-group" }
}

# -----------------------------------------------------------------------------
# Parameter Group
# Note: pgvector is installed as a SQL extension (CREATE EXTENSION vector;),
# it does NOT need shared_preload_libraries on RDS.
# -----------------------------------------------------------------------------
resource "aws_db_parameter_group" "postgres16" {
  name_prefix = "${local.prefix}-pg16-"
  family      = "postgres16"
  description = "PostgreSQL 16 for ${local.prefix}"

  tags = { Name = "${local.prefix}-pg16-params" }

  lifecycle { create_before_destroy = true }
}

# -----------------------------------------------------------------------------
# RDS Instance
# -----------------------------------------------------------------------------
resource "aws_db_instance" "main" {
  identifier = "${local.prefix}-postgres"

  engine         = "postgres"
  engine_version = "16"
  instance_class = var.db_instance_class

  db_name  = var.db_name
  username = var.db_username
  password = random_password.db_password.result

  allocated_storage     = 20
  max_allocated_storage = 50
  storage_type          = "gp3"
  storage_encrypted     = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  parameter_group_name   = aws_db_parameter_group.postgres16.name

  multi_az            = false
  publicly_accessible = false
  skip_final_snapshot = true

  backup_retention_period = 1

  tags = { Name = "${local.prefix}-postgres" }
}

# -----------------------------------------------------------------------------
# Auto-generated DB password stored in Secrets Manager
# -----------------------------------------------------------------------------
resource "random_password" "db_password" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = "${local.prefix}/db-credentials"
  description             = "RDS credentials for ${local.prefix}"
  recovery_window_in_days = 7

  tags = { Name = "${local.prefix}-db-creds" }
}

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.db_username
    password = random_password.db_password.result
    host     = aws_db_instance.main.address
    port     = aws_db_instance.main.port
    dbname   = var.db_name
  })
}
