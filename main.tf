#step 1: create the VPC
resource "aws_vpc" "main" {
  cidr_block       = var.vpc_cidr
  instance_tenancy = "default"

  tags = merge ( 
    var.vpc_tags,
    local.common_tags
  )
}  

#Step 2: Create the Internet Gateway using VPC id created from above block of code
resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = merge ( 
    var.vpc_tags,
    local.common_tags
  )
}

