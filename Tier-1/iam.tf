locals {
  loadbalancer_controller_service_account_name = "wso2pc-sa-loadbalancer-controller-role"
  csi_secret_driver_service_account_name       = "wso2pc-sa-csi-secret-role"
  csi_ebs_driver_service_account_name          = "wso2pc-sa-csi-ebs-role"
  wso2_apim_service_account_name               = "wso2pc-sa-wso2am-apim"
}

##### IAM role for management VM, also grant access to eks cluster via EKS access entry
module "management_vm_iam_policy" {
  source      = "git::https://github.com/wso2/aws-terraform-modules.git//modules/aws/IAM-Policy?ref=UnitOfWork"
  project     = var.project
  environment = var.environment
  region      = var.region
  tags        = var.default_tags
  application = "management-vm"
  policy      = file("${path.module}/resources/management-vm-iam-policy.json")
}

module "management_vm_role" {
  source      = "git::https://github.com/wso2/aws-terraform-modules.git//modules/aws/IAM-Role?ref=UnitOfWork"
  project     = var.project
  environment = var.environment
  region      = var.region
  tags        = var.default_tags
  application = "management-vm"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })
  policy_arns = [
    module.management_vm_iam_policy.iam_policy_arn,
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  ]
}

#####  IAM Role used by AWS Loadbalance controller via OIDC.
module "lb_controller_iam_policy" {
  source      = "git::https://github.com/wso2/aws-terraform-modules.git//modules/aws/IAM-Policy?ref=UnitOfWork"
  project     = var.project
  environment = var.environment
  region      = var.region
  tags        = var.default_tags
  application = "lb-controller"
  policy      = file("${path.module}/resources/aws-loadbalancer-controller-iam-policy.json")
}
