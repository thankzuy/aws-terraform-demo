# PostgreSQL on Amazon RDS, in the private subnets, reachable only from the app.
#
# The password is generated during apply and written straight to RDS and to
# Secrets Manager (where the app reads it). It is never stored in Terraform's
# state: "ephemeral" values and write-only arguments, Terraform 1.11+.

ephemeral "random_password" "db" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "db_password" {
  #checkov:skip=CKV_AWS_149:The AWS-managed key is enough here; a customer-managed KMS key costs extra.
  #checkov:skip=CKV2_AWS_57:Rotation would need the app to restart to pick up the new password. Bump password_version to rotate.
  name        = "${var.name}-db-password"
  description = "Password of the ${var.name} database"

  # Delete straight away on destroy, so the environment can be recreated
  # with the same name. Keep the default 30-day recovery window in production.
  recovery_window_in_days = var.deletion_protection ? 30 : 0
}

# Refuse unencrypted connections.
resource "aws_db_parameter_group" "this" {
  name   = var.name
  family = "postgres${split(".", var.engine_version)[0]}"

  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }
}

resource "aws_db_subnet_group" "this" {
  name       = var.name
  subnet_ids = var.subnet_ids
}

resource "aws_security_group" "db" {
  name        = "${var.name}-db"
  description = "PostgreSQL, reachable only from the app"
  vpc_id      = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "PostgreSQL from the app containers"
  referenced_security_group_id = var.client_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_db_instance" "this" {
  #checkov:skip=CKV_AWS_118:Enhanced monitoring needs an extra IAM role and costs extra; basic CloudWatch metrics are on.
  #checkov:skip=CKV_AWS_129:Exporting logs to CloudWatch costs extra; turn it on for production.
  #checkov:skip=CKV_AWS_157:Multi-AZ doubles the cost; it's a variable (db_multi_az) to turn on for production.
  #checkov:skip=CKV_AWS_293:Deletion protection is a variable, off so the demo can be destroyed.
  #checkov:skip=CKV_AWS_353:Performance Insights is not needed for this demo.
  #checkov:skip=CKV2_AWS_30:Query logging is not needed for this demo.
  identifier     = var.name
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name             = "app"
  username            = "app"
  password_wo         = ephemeral.random_password.db.result
  password_wo_version = var.password_version

  parameter_group_name   = aws_db_parameter_group.this.name
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  backup_retention_period             = var.backup_retention_days
  copy_tags_to_snapshot               = true
  auto_minor_version_upgrade          = true
  iam_database_authentication_enabled = true
  apply_immediately                   = true

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = !var.deletion_protection
  final_snapshot_identifier = var.deletion_protection ? "${var.name}-final" : null
}

# Stored once the database exists. If creating the database fails, the retry
# generates a new password for both, so the two always match.
resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id                = aws_secretsmanager_secret.db_password.id
  secret_string_wo         = ephemeral.random_password.db.result
  secret_string_wo_version = var.password_version

  depends_on = [aws_db_instance.this]
}
