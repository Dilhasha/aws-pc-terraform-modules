output "region" {
  value = var.region
}
output "vpc_id" {
  value = module.vpc.vpc_id
}
output "public_security_group_id" {
  value = module.vpc.public_security_group_id
}
output "ecr_repository_name" {
  value = module.ecr.ecr_repository_url
}
