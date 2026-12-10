# One environment (staging or production): network, database and app.
# The same code builds both; envs/<environment>.tfvars sets the differences.

data "aws_caller_identity" "current" {}

locals {
  name       = "${var.project}-${var.environment}"
  account_id = data.aws_caller_identity.current.account_id
  image      = "${local.account_id}.dkr.ecr.${var.region}.amazonaws.com/${var.project}:${var.image_tag}"

  # The region's zones a and b, unless availability_zones names others.
  availability_zones = length(var.availability_zones) > 0 ? var.availability_zones : ["${var.region}a", "${var.region}b"]
}

module "network" {
  source = "../modules/network"

  name               = local.name
  cidr_block         = var.vpc_cidr
  availability_zones = local.availability_zones
}

module "database" {
  source = "../modules/database"

  name                     = local.name
  vpc_id                   = module.network.vpc_id
  subnet_ids               = module.network.private_subnet_ids
  client_security_group_id = module.service.app_security_group_id
  instance_class           = var.db_instance_class
  allocated_storage        = var.db_allocated_storage
  backup_retention_days    = var.db_backup_retention_days
  multi_az                 = var.db_multi_az
  deletion_protection      = var.db_deletion_protection
}

module "service" {
  source = "../modules/service"

  name                     = local.name
  vpc_id                   = module.network.vpc_id
  vpc_cidr                 = var.vpc_cidr
  public_subnet_ids        = module.network.public_subnet_ids
  image                    = local.image
  cpu                      = var.app_cpu
  memory                   = var.app_memory
  desired_count            = var.app_desired_count
  max_count                = var.app_max_count
  log_retention_days       = var.log_retention_days
  domain_name              = var.domain_name
  route53_zone_name        = var.route53_zone_name
  permissions_boundary_arn = "arn:aws:iam::${local.account_id}:policy/${var.project}-permissions-boundary"

  # The app reads PostgreSQL's standard connection variables.
  environment = {
    PGHOST     = module.database.address
    PGPORT     = tostring(module.database.port)
    PGDATABASE = module.database.db_name
    PGUSER     = module.database.username
    PGSSLMODE  = "require"
  }

  secrets = {
    PGPASSWORD = module.database.password_secret_arn
  }

  secret_arns = [module.database.password_secret_arn]
}
