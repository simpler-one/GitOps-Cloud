variable "subnet_config" {
  description = "subnets of the architecture"
  type = map(object({
    cidr = string
    az   = string
    type = string
  }))
}