# Staging: smallest sizes. Deployed automatically on every push to main.
environment = "staging"
vpc_cidr    = "10.10.0.0/16"

# The subnets go in the region's zones a and b. If your account lacks one of
# them (in us-west-1 or ap-northeast-1, for example), name two zones it has:
# availability_zones = ["us-west-1b", "us-west-1c"]

app_cpu           = 256
app_memory        = 512
app_desired_count = 1
app_max_count     = 2

db_instance_class        = "db.t4g.micro"
db_allocated_storage     = 20
db_backup_retention_days = 1
db_multi_az              = false
db_deletion_protection   = false

log_retention_days = 7

# Optional HTTPS on your own domain (needs a Route 53 hosted zone):
# domain_name       = "staging.example.com"
# route53_zone_name = "example.com"
