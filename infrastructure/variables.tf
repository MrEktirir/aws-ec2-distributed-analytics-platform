variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-central-1"
}

variable "aws_profile" {
  description = "AWS CLI authentication profile"
  type        = string
  default     = null
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name"
  type        = string
}

variable "primary_subnet_id" {
  description = "Subnet for primary API and placement group instances"
  type        = string
}

variable "secondary_subnet_id" {
  description = "Subnet in a different availability zone"
  type        = string
}
