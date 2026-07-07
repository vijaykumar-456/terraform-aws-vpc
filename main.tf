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

# #Step 3: Create the Subnets using  VPC ID - us-east-1a and us-east-2a
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidar)
  vpc_id = aws_vpc.main.id
  cidr_block = var.public_subnet_cidar[count.index]
  availability_zone = local.az_names[count.index]
  map_public_ip_on_launch = true

  tags = merge (
    var.public_subnet_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-public-${split("-", local.az_names[count.index])[2]}"
      # Name = roboshop-dev-public-1a, roboshop-dev-public-1b
    }
  )
}

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidar)
  vpc_id = aws_vpc.main.id
  cidr_block = var.private_subnet_cidar[count.index]
  availability_zone = local.az_names[count.index]
  map_public_ip_on_launch = false

  tags = merge (
    var.private_subnet_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-private-${split("-", local.az_names[count.index])[2]}"
      # Name = roboshop-dev-private-1a, roboshop-dev-private-1b
    }
  )
}

resource "aws_subnet" "database" {
  count = length(var.database_subnet_cidar)
  vpc_id = aws_vpc.main.id
  cidr_block = var.database_subnet_cidar[count.index]
  availability_zone = local.az_names[count.index]
  map_public_ip_on_launch = false

  tags = merge (
    var.database_subnet_tags,
    local.common_tags,
    {
      Name = "${local.common_name}-database-${split("-", local.az_names[count.index])[2]}"
      # Name = roboshop-dev-database-1a, roboshop-dev-database-1b
    }
  )
}

# Step 4: Create subnet table for public, private and database cidars
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = merge (
    var.public_route_table_tags,
    local.common_tags,
    {
    Name = "${local.common_name}-public"
  }
  )
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = merge (
    var.private_route_table_tags,
    local.common_tags,
    {
    Name = "${local.common_name}-private"
  }
  )
}

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.main.id

  tags = merge (
    var.database_route_table_tags,
    local.common_tags,
    {
    Name = "${local.common_name}-database"
  }
  )
}

# Step 5: Create Associate the Route Table with your Subnet
resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidar)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  count = length(var.private_subnet_cidar)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "database" {
  count = length(var.database_subnet_cidar)
  subnet_id      = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database.id
}

#Step 6: Create NAT Gateways to Private and database 
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(
    var.eip_tag,
    local.common_tags,
    {
      Name= "${local.common_name}-nat"
    }
  )
}

# Step 7: Create resource for nat gateway
resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge (
    var.nat_gateway_tags,
    local.common_tags
  )

  # To ensure proper ordering, it is recommended to add an explicit dependency
  # on the Internet Gateway for the VPC.
  depends_on = [aws_internet_gateway.gw]
}

resource "aws_route" "public" {
  route_table_id            = aws_route_table.public.id
  destination_cidr_block    = "0.0.0.0/0"
  gateway_id =  aws_internet_gateway.gw.id
}

resource "aws_route" "private" {
  route_table_id            = aws_route_table.private.id
  destination_cidr_block    = "0.0.0.0/0"
  nat_gateway_id =  aws_nat_gateway.main.id
}

resource "aws_route" "database" {
  route_table_id            = aws_route_table.database.id
  destination_cidr_block    = "0.0.0.0/0"
  nat_gateway_id =  aws_nat_gateway.main.id
}