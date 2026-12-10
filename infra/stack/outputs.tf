output "url" {
  description = "Where the app is reachable."
  value       = module.service.url
}

output "cluster_name" {
  value = module.service.cluster_name
}

output "service_name" {
  value = module.service.service_name
}

output "log_group_name" {
  value = module.service.log_group_name
}

output "database_address" {
  value = module.database.address
}
