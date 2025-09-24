module "ssh-key" {
  source         = "git::https://github.com/wso2/aws-terraform-modules.git//modules/aws/EC2-SSH-Key?ref=UnitOfWork"
  region         = var.region
  project        = var.project
  environment    = var.environment
  tags           = var.default_tags
  application    = var.application
  ssh_public_key = var.ssh_public_key
}

module "vpc" {
  source             = "git::https://github.com/wso2/aws-cloud-terraform-modules.git//Network/VPC_Single?ref=main"
  region             = var.region
  project            = var.project
  environment        = var.environment
  application        = var.application
  default_tags       = var.default_tags
  vpc_cidr_range     = var.vpc_cidr_range
  public_subnets     = local.public_subnets
  app_subnets        = local.app_subnets
  database_subnets   = local.database_subnets
  management_subnets = local.management_subnets
  public_security_group_ingress_rules = flatten([
    for cidr in var.public_allow_cidrs : [{
      ip_protocol = "tcp"
      from_port   = 80
      to_port     = 80
      cidr_block  = cidr
      },
      {
        ip_protocol = "tcp"
        from_port   = 443
        to_port     = 443
        cidr_block  = cidr
      },
    ]
  ])

  nat_redundancy     = false
  availability_zones = local.availability_zones
}

module "ecr" {
  source          = "git::https://github.com/wso2/aws-terraform-modules.git//modules/aws/ECR?ref=UnitOfWork"
  project         = var.project
  environment     = var.environment
  region          = var.region
  application     = var.application
  tags            = var.default_tags
  image_repo_name = "wso2_integration_private_cloud"
  image_tag_mutability = "MUTABLE"
}

module "management_vm" {
  source             = "git::https://github.com/wso2/aws-cloud-terraform-modules.git//Compute/VM-Management?ref=main"
  region             = var.region
  project            = var.project
  environment        = var.environment
  application        = var.application
  default_tags       = var.default_tags
  ami_id             = var.management_ami_id
  ec2_instance_type  = var.management_size
  root_volume_size   = 20
  iam_role_name      = module.management_vm_role.iam_role_name
  ssh_key_name       = module.ssh-key.ssk_key_name
  security_group_ids = [aws_security_group.management_vm_sg.id]
  subnet_id = module.vpc.public_subnets_id[0] # Move to public subnet
  # security_group_ids = [module.vpc.app_security_group_id]
  # subnet_id          = module.vpc.app_subnets_id[0]
}

resource "aws_security_group" "management_vm_sg" {
  name_prefix = "${var.project}-${var.environment}-management-vm"
  vpc_id      = module.vpc.vpc_id

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.public_allow_cidrs
  }

  # Kubectl API server access (if running kubectl proxy)
  ingress {
    from_port   = 8001
    to_port     = 8001
    protocol    = "tcp"
    cidr_blocks = var.public_allow_cidrs
  }

  # Custom kubectl service port (adjust as needed)
  ingress {
    from_port   = 7007
    to_port     = 7007
    protocol    = "tcp"
    cidr_blocks = var.public_allow_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.default_tags
}

# Create Elastic IP for management VM
resource "aws_eip" "management_vm_eip" {
  domain = "vpc"
  tags = merge(var.default_tags, {
    Name = "${var.project}-${var.environment}-management-vm-eip"
  })
}

# Associate EIP with management VM
resource "aws_eip_association" "management_vm_eip_association" {
  instance_id   = module.management_vm.instance_id
  allocation_id = aws_eip.management_vm_eip.id
}