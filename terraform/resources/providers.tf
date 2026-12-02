# Provider configurations remain standard with exec tokens
provider "kubernetes" {
  host                   = var.eks_cluster.endpoint
  cluster_ca_certificate = base64decode(var.eks_cluster.ca_data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", var.eks_cluster.name, "--region", "ap-south-1"]
  }
}

provider "helm" {
  kubernetes {
    host                   = var.eks_cluster.endpoint
    cluster_ca_certificate = base64decode(var.eks_cluster.ca_data)

    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", var.eks_cluster.name, "--region", "ap-south-1"]
    }
  }
}

# Configure kubectl provider for late-binding manifest execution
provider "kubectl" {
  host                   = var.eks_cluster.endpoint
  cluster_ca_certificate = base64decode(var.eks_cluster.ca_data)
  load_config_file       = false

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", var.eks_cluster.name, "--region", "ap-south-1"]
  }
}