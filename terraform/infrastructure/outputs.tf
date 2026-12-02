output "vpc_id" {
    value = aws_vpc.vpc.id
} 

output "subnet_ids" {
  value = { for k, s in aws_subnet.subnets : k => s.id }
}

output "public_subnet_ids" {
  value = [for k, s in aws_subnet.subnets : s.id if var.subnet_config[k].type == "public"]
}

output "private_subnet_ids" {
  value = [for k, s in aws_subnet.subnets : s.id if var.subnet_config[k].type == "private"]
}