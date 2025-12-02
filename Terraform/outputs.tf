#############################
# Outputs
#############################

output "bastion_ip" {
  description = "Provides the Ip Address of the Bastion Host in the Public subnet"
  value       = aws_instance.bastion_instance.public_ip
}

output "private_ip" {
  description = "Provides the Ip Address of the Private Host in the Private subnet"
  value       = aws_instance.private_instance.private_ip
}

output "private_key_path" {
  description = "Provide the path of the Key Pair stored in the local machine"
  value       = local_file.upload_private_key.filename

}
