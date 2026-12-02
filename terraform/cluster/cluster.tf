# EKS cluster and node group setup (role, policy, creation) 

## Control Plane
resource "aws_iam_role" "eks_cluster_role" {
  name = "gitops-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "eks.amazonaws.com"
      }
    }]
  })

  tags = {
    Name = "terraform-gitops-eks"
  }
}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks_cluster_role.name
}

resource "aws_eks_cluster" "eks" {
    
  name     = "gitops-cluster"
  role_arn = aws_iam_role.eks_cluster_role.arn

  vpc_config {
    subnet_ids = var.private_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = true
  }

  access_config {
    authentication_mode = "API_AND_CONFIG_MAP"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy
  ]

  tags = {
    Name = "terraform-gitops-eks"
  }

}

## Node Group

resource "aws_iam_role" "eks_node_group_role" {

  name = "gitops-eks-node-group-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })

  tags = {
    Name = "terraform-gitops-eks"
  }

}

resource "aws_iam_role_policy_attachment" "eks_worker_node_policy" {
  
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.eks_node_group_role.name

}

resource "aws_iam_role_policy_attachment" "eks_cni_policy" {

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.eks_node_group_role.name

}

resource "aws_iam_role_policy_attachment" "eks_container_registry_read_only" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.eks_node_group_role.name
}

# EBS CSI Driver Policy for Node Group (Allows disk attachments for Postgres PV)
# resource "aws_iam_role_policy_attachment" "eks_ebs_csi_policy" {
  
#   policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
#   role       = aws_iam_role.eks_node_group_role.name

# }

resource "aws_eks_node_group" "private_nodes" {
  
  cluster_name    = aws_eks_cluster.eks.name
  node_group_name = "gitops-private-node-group"
  node_role_arn   = aws_iam_role.eks_node_group_role.arn

  subnet_ids = var.private_subnet_ids

  capacity_type  = "ON_DEMAND"
  instance_types = ["t3.medium"]

  scaling_config {
    desired_size = 1
    max_size     = 2
    min_size     = 1
  }

  update_config {
    max_unavailable = 1
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node_policy,
    aws_iam_role_policy_attachment.eks_cni_policy,
    aws_eks_addon.vpc_cni,
    aws_iam_role_policy_attachment.eks_container_registry_read_only,
    # aws_iam_role_policy_attachment.eks_ebs_csi_policy
  ]

  tags = {
    Name = "terraform-gitops-eks"
  }

}

# data section

# / this generates cluster's bearer token which can be passed on to 
# / resources (kubectl_manifest, helm_release(actually their providers)) for linkage.
data "aws_eks_cluster_auth" "cluster" {

  name = aws_eks_cluster.eks.name

}


data "tls_certificate" "eks_tls" {

  url = aws_eks_cluster.eks.identity[0].oidc[0].issuer

}

# OIDC setup

resource "aws_iam_openid_connect_provider" "eks_oidc" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks_tls.certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.eks.identity[0].oidc[0].issuer

  tags = {
    Name = "terraform-gitops-eks"
  }
}

# Access of kubectl by GHA, to delete the argo components

resource "aws_eks_access_entry" "github_actions" {
  cluster_name  = aws_eks_cluster.eks.name
  principal_arn = var.github_actions_role_arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "github_actions_admin" {
  cluster_name  = aws_eks_cluster.eks.name
  principal_arn = aws_eks_access_entry.github_actions.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [aws_eks_access_entry.github_actions]
}

resource "aws_eks_addon" "vpc_cni" {
  cluster_name                = aws_eks_cluster.eks.id
  addon_name                  = "vpc-cni"
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  configuration_values = jsonencode({
    env = {
      ENABLE_PREFIX_DELEGATION = "true"
    }
  })

  depends_on = [
    aws_eks_cluster.eks,
    aws_eks_access_policy_association.github_actions_admin
  ]
}