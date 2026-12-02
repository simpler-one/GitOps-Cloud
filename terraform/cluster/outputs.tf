output "eks_cluster" {
    value = {
        id = aws_eks_cluster.eks.id
        name = aws_eks_cluster.eks.name 
        endpoint = aws_eks_cluster.eks.endpoint
        ca_data = aws_eks_cluster.eks.certificate_authority[0].data
    } 
}

output "eks_oidc_arn" {
    value = aws_iam_openid_connect_provider.eks_oidc.arn
}


