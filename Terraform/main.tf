terraform {
  required_providers {
    # Require AWS Provider for creating resources in AWS
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }

    # Require TLS Provider for creating SSH Key Pair

    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }

    # Require Local Provider for writing private key to file on local machine
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

}


######################
# SSH Key Pair
######################

# Will create a new ssh key and assign to the Variable
resource "tls_private_key" "ssh_key" {
  algorithm = "RSA"
  rsa_bits  = var.keypair_bits
}

# Will get the public key from the ssh key and upload to AWS as an EC2 key Pair. Instance Using this key pair will accept the connection from the clients who have the matching private key

resource "aws_key_pair" "ec2_keypair" {
  key_name   = var.keyPairName
  public_key = tls_private_key.ssh_key.public_key_openssh
}

# Will get the Private key from the tls_private key resource and write to a file on local machine 

resource "local_file" "upload_private_key" {
  content              = tls_private_key.ssh_key.private_key_pem
  filename             = "${path.module}/bastion-key.pem" # Create a private key file in the current module directory
  file_permission      = "400"                            # Read permission only for the owner
  directory_permission = "0755"                           # read, write, execute permission for the owners
}


# Create a VPC

resource "aws_vpc" "bastion_vpc" {
  cidr_block           = var.aws_vpc_cidr_range # IP Address Range from 10.0.0.0 to 10.0.255.255
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "Bastion-Project-VPC"
  }

}

# Create a Public Subnet
resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.bastion_vpc.id
  cidr_block              = "10.0.1.0/24" # Ip Address Range is 10.0.1.0 to 10.0.1.255
  map_public_ip_on_launch = true          # When a new instance is launched a public Ip address will be assigned to the instance
  availability_zone       = "ap-south-1a"

}

resource "aws_subnet" "private_subnet" {
  vpc_id                  = aws_vpc.bastion_vpc.id
  cidr_block              = "10.0.2.0/24" # Ip Address Range is 10.0.2.0 to 10.0.2.255
  map_public_ip_on_launch = false
  availability_zone       = "ap-south-1a"

}

# Create an Internet Gateway So that Our resources in public subnet can connect to the Internet 

resource "aws_internet_gateway" "bastion_igw" {
  vpc_id = aws_vpc.bastion_vpc.id

  tags = {
    Name = "Bastion-Proj-Igw"
  }

}

# Create a Route Table for Public Subnet
resource "aws_route_table" "public_subnet_rt" {
  vpc_id = aws_vpc.bastion_vpc.id
}

# Create a Route to all traffic going to anywhere send it to the Internet Gateway
resource "aws_route" "public_internet_route" {
  route_table_id         = aws_route_table.public_subnet_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.bastion_igw.id

}

# Binds the Public Subnet with the Public Route Table so instance in the subnet can reach internet
resource "aws_route_table_association" "public_subnet_rta" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_subnet_rt.id
}

# Create a SG to the Public Subnet Ibstance to allow port 22 to access the bastion Host using SSH Key Pair
resource "aws_security_group" "public_sg" {
  name        = "bastion-public-sg"
  description = "Security Group will allow SSH access from My IP to the Bastion Host"
  vpc_id      = aws_vpc.bastion_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

}

# Create a SG to the Private Subnet Instance to allow port 22 only from the Bastion Host SG 
resource "aws_security_group" "private_subnet_sg" {
  name        = "bastion-private-sg"
  description = "SG allow port 22 only from the Bastion Host SG"
  vpc_id      = aws_vpc.bastion_vpc.id
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.public_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }


}

# Find the latest Ubuntu AMI in the Specified region using Data Source

data "aws_ami" "ubuntu_ami" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

}


##################
# EC2 Instances
##################


resource "aws_instance" "bastion_instance" {
  ami                         = data.aws_ami.ubuntu_ami.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public_subnet.id
  key_name                    = aws_key_pair.ec2_keypair.key_name
  vpc_security_group_ids      = [aws_security_group.public_sg.id]
  associate_public_ip_address = true # Assign a public Ip address to the Instance

  tags = {
    name = "bastion/Jump-host"
  }

}

resource "aws_instance" "private_instance" {
  ami                    = data.aws_ami.ubuntu_ami.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.private_subnet.id
  key_name               = aws_key_pair.ec2_keypair.key_name
  vpc_security_group_ids = [aws_security_group.private_subnet_sg.id]
  #associate_public_ip_address = true 

  tags = {
    name = "private host"
  }

}


