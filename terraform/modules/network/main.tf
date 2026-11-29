# =============================================================================
# CloudShield — Network Module — Main
# modules/network/main.tf
#
# Creates the complete network infrastructure:
#   - VPC with DNS support enabled
#   - Public subnet (EC2 instances with public IPs)
#   - Private subnet (reserved, for future DB/internal services)
#   - Internet Gateway (allows public subnet to reach the internet)
#   - Route tables and associations
# =============================================================================

# -----------------------------------------------------------------------------
# VPC — Virtual Private Cloud
# This is the isolated network container for all CloudShield resources
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true  # Required for EC2 public DNS names
  enable_dns_support   = true  # Required for DNS resolution within VPC

  tags = {
    Name = "cloudshield-vpc"
  }
}

# -----------------------------------------------------------------------------
# Public Subnet
# EC2 instances in this subnet get public IP addresses
# Internet traffic flows through the Internet Gateway
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = "${var.aws_region}a"  # Use first AZ in the region

  # Automatically assign public IPs to instances launched in this subnet
  map_public_ip_on_launch = true

  tags = {
    Name = "cloudshield-public-subnet"
    Type = "public"
  }
}

# -----------------------------------------------------------------------------
# Private Subnet
# No direct internet access — for future use (databases, internal services)
# Resources here communicate through NAT Gateway (not provisioned by default)
# -----------------------------------------------------------------------------
resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidr
  availability_zone = "${var.aws_region}a"

  # Private subnet instances do NOT get public IPs
  map_public_ip_on_launch = false

  tags = {
    Name = "cloudshield-private-subnet"
    Type = "private"
  }
}

# -----------------------------------------------------------------------------
# Internet Gateway
# Connects the VPC to the public internet
# Required for instances in the public subnet to reach/be reached from internet
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "cloudshield-igw"
  }
}

# -----------------------------------------------------------------------------
# Public Route Table
# Routes internet-bound traffic (0.0.0.0/0) through the Internet Gateway
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  # Default route: send all non-local traffic to the Internet Gateway
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "cloudshield-public-rt"
  }
}

# Associate the public route table with the public subnet
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# Private Route Table
# Default local routing only (no internet access)
# If you add a NAT Gateway later, add a route here pointing to it
# -----------------------------------------------------------------------------
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  # No internet route — private subnet traffic stays within VPC
  tags = {
    Name = "cloudshield-private-rt"
  }
}

# Associate the private route table with the private subnet
resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}
