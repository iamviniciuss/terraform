
# Output do IP público fixo para conexão
output "instance_public_ip" {
  value = aws_eip.app_eip.public_ip
}

output "postgres_connection_string" {
  value = "postgresql://postgres:postgres123@${aws_eip.app_eip.public_ip}:5432/mydb"
}
