module "infrastructure" {
  source = "./infrastructure"
  subnet_config = var.subnet_config
}

module "cluster" {
  source = "./cluster"
  github_actions_role_arn = var.github_actions_role_arn
  subnet_ids         = module.infrastructure.subnet_ids
  public_subnet_ids  = module.infrastructure.public_subnet_ids
  private_subnet_ids = module.infrastructure.private_subnet_ids
  depends_on = [module.infrastructure]
}

module "resources" {
  source = "./resources"
  github_runner_token = var.github_runner_token
  eks_cluster = module.cluster.eks_cluster
  vpc = module.infrastructure.vpc_id
  eks_oidc_arn = module.cluster.eks_oidc_arn
  # depends_on = [module.cluster]
}