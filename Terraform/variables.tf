variable "aws_region" {
  description = "Mention the Region in the AWS"
  type        = string
  default     = "ap-south-1"
}

variable "keypair_bits" {
  description = "Mention the bits to create a Key Pair"
  type        = number
  default     = 4096
}

variable "keyPairName" {
  description = "Mention the name of the Key Pair that need to assigned to the EC2 Instance of bastion host"
  type        = string
  default     = "bastion-host"
}

variable "aws_vpc_cidr_range" {
  description = "Mention the Range of the Ip Address in the VPC"
  type        = string
  default     = "10.0.0.0/16"
}
variable "instance_type" {
  description = "mention the type of the instance in the bastion Instance"
  type        = string
  default     = "t3.micro"
}
