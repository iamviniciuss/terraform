output "security_group_id" {
  value = aws_security_group.app_sg.id
}

output "subnet_id" {
  value = aws_subnet.default_subnet.id
}

output "internet_gateway_id" {
  value = aws_internet_gateway.default_igw.id
}