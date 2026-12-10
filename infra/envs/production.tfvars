# Production: two tasks in two availability zones, longer backups and logs.
# Deployed after staging, once someone approves it in GitHub.
environment = "production"
vpc_cidr    = "10.20.0.0/16"

# The subnets go in the region's zones a and b. If your account lacks one of
# them (in us-west-1 or ap-northeast-1, for example), name two zones it has:
# availability_zones = ["us-west-1b", "us-west-1c"]

app_cpu           = 256
app_memory        = 512
app_desired_count = 2
app_max_count     = 4

db_instance_class        = "db.t4g.micro"
db_allocated_storage     = 20
db_backup_retention_days = 7
db_multi_az              = false # true for a real production setup: a standby copy (doubles the cost)
db_deletion_protection   = false # true for a real production setup; false so the demo can be destroyed

log_retention_days = 30

# Optional HTTPS on your own domain (needs a Route 53 hosted zone):
# domain_name       = "app.example.com"
# route53_zone_name = "example.com"
