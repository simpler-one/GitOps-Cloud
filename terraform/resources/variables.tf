variable "github_runner_token" {
  type = string
  sensitive = true
}

variable "vpc" {
  type = string
}

variable "eks_cluster" {
  type = object ({
    id = string
    name = string
    endpoint = string
    ca_data = string
  })
}

variable "eks_oidc_arn" {
  type = string
}
