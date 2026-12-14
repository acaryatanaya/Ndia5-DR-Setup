locals {
  # ---- Secrets encryption key ----
  create_kms = var.create_kms_key && var.kms_key_arn == null
  use_kms    = local.create_kms || var.kms_key_arn != null
  
  kms_arn    = local.create_kms ? aws_kms_key.this[0].arn : var.kms_key_arn

  # ---- Single worker node group ----
  nodes = {
    (var.node_group_name) = 1
  }

  node_policy_arns = toset(concat([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
  ], var.node_additional_policy_arns))

  # Nodes get BOTH: the cluster security group EKS creates (it already allows control plane <-> node traffic)
  # and the node security group created in this module.
  node_security_group_ids = [
    aws_eks_cluster.this.vpc_config[0].cluster_security_group_id,
    aws_security_group.node.id,
  ]

  # ---- Add-ons: IRSA roles for the ones that need AWS API access ----
  irsa_definitions = {
    "vpc-cni" = {
      namespace       = "kube-system"
      service_account = "aws-node"
      policy_arn      = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
    }
    "aws-ebs-csi-driver" = {
      namespace       = "kube-system"
      service_account = "ebs-csi-controller-sa"
      policy_arn      = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
    }
    "fluent-bit" = {
      namespace       = "fluent-bit"
      service_account = "fluent-bit"
      policy_arn      = null
    }
  }

  # Only build roles for add-ons that were actually requested.
  irsa_roles = {
    for k, v in local.irsa_definitions : k => v if contains(keys(var.addons), k)
  }

  # Service Account Configuration For Application Services
  application_irsa_roles = var.application_irsa_roles

  application_irsa_policy_attachments = {
    for attachment in flatten([
      for role_key, role in var.application_irsa_roles : [
        for policy_arn in role.policy_arns : {
          key        = "${role_key}-${replace(policy_arn, "/", "-")}"
          role_key   = role_key
          policy_arn = policy_arn
        }
      ]
    ]) : attachment.key => attachment
  }

  oidc_provider_url_bare = replace(aws_iam_openid_connect_provider.this.url, "https://", "")
}
