output "identifier" {
  value = aws_db_instance.this.identifier
}

output "address" {
  value = aws_db_instance.this.address
}

output "port" {
  value = aws_db_instance.this.port
}

output "db_name" {
  value = aws_db_instance.this.db_name
}

output "username" {
  value = aws_db_instance.this.username
}

output "password_secret_arn" {
  description = "Secrets Manager secret holding the database password."
  # From the stored version, so whatever uses it waits until the password is in.
  value = aws_secretsmanager_secret_version.db_password.arn
}
