variable "github_actions_role_arn" {
  type = string
  sensitive = true
}

variable "subnet_ids" {
  type = map(string)
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}