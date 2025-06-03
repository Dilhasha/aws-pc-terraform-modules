variable "project" {
  type        = string
  description = "Project"
}
variable "environment" {
  type        = string
  description = "Environment"
}
variable "region" {
  type        = string
  description = "Region"
}
variable "application" {
  type        = string
  description = "Application"
}
variable "default_tags" {
  type        = map(string)
  description = "Map of default tags to apply to all resources deployed during Private Cloud deployment."
}
variable "enable_tier_two" {
  type        = bool
  description = "Enable Tier two."
}
variable "az_distribution" {
  type        = number
  default     = 2
  description = "Number of AZ that subnets should be created. Should be align with the number of AZ in the region."
}
variable "vpc_cidr_range" {
  type        = string
  description = "CIDR range for VPC created during Private Cloud deployment."
  default     = "10.0.0.0/16"
}
variable "k8s_version" {
  type        = string
  description = "K8s version for Private Cloud deployment."
}
variable "mysql_db_type" {
  type        = string
  description = "RDS Database type for Private Cloud deployment."
}
variable "eks_instance_types" {
  type        = list(string)
  default     = ["t3a.medium"]
  description = "EKS instance type for Private Cloud deployment."
}
variable "eks_instance_count" {
  type        = number
  default     = 4
  description = "Number of EKS instances for Private Cloud deployment."
}
variable "management_ami_id" {
  type        = string
  description = "AMI id for management instance."
}
variable "management_size" {
  type        = string
  description = "Instance type for Management VM"
  default = "t3a.nano"
}
variable "public_allow_cidrs" {
  type        = list(string)
  description = "List of CIDR ranges allow to access Private Cloud deployment."
}
variable "ssh_public_key" {
  type        = string
  description = "SSH public key as a sting."
}
