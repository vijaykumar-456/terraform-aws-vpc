#Create locals with permanent names which will be common in all resources
locals {
    common_tags = {
        Project = var.project
        Environment = var.environment
        Terraform = "true"
        Name = local.common_name
    }
    common_name = "${var.project}-${var.environment}" #roboshop-dev
}