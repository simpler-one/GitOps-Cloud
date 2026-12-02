resource "aws_vpc" "vpc"{
  
  cidr_block = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "terraform-gitops-eks"
  }

}

resource "aws_subnet" "subnets"{
  
  for_each = var.subnet_config
  
  vpc_id = aws_vpc.vpc.id
  cidr_block = each.value.cidr
  availability_zone = each.value.az

  tags = merge(
    {
        Name = "terraform-gitops-eks"
        "kubernetes.io/cluster/gitops-cluster" = "shared"
    },
    each.value.type == "public" ? { "kubernetes.io/role/elb" = "1" } : {},
    each.value.type == "private" ? { "kubernetes.io/role/internal-elb" = "1" } : {}, 
  )

}

resource "aws_internet_gateway" "igw"{
    
    vpc_id = aws_vpc.vpc.id
    tags = {
        Name = "terraform-gitops-eks"
    }

}

## route tables configurations

resource "aws_route_table" "public_1_rt"{

    vpc_id = aws_vpc.vpc.id

    route {
        cidr_block = "10.0.0.0/16"
        gateway_id = "local"
    }

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.igw.id
    } 

    tags = {
        Name = "terraform-gitops-eks"
    }

}

resource "aws_route_table_association" "public_1_a"{

    subnet_id = aws_subnet.subnets["public_1"].id
    route_table_id = aws_route_table.public_1_rt.id

}

resource "aws_route_table" "public_2_rt"{

    vpc_id = aws_vpc.vpc.id

    route {
        cidr_block = "10.0.0.0/16"
        gateway_id = "local"
    }

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.igw.id
    } 

    tags = {
        Name = "terraform-gitops-eks"
    }

}

resource "aws_route_table_association" "public_2_a"{

    subnet_id = aws_subnet.subnets["public_2"].id
    route_table_id = aws_route_table.public_2_rt.id

}

resource "aws_route_table" "private_1_rt"{

    vpc_id = aws_vpc.vpc.id

    route {
        cidr_block = "10.0.0.0/16"
        gateway_id = "local"
    }

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_nat_gateway.rnat.id
    }

    tags = {
        Name = "terraform-gitops-eks"
    }

}

resource "aws_route_table_association" "private_1_a"{

    subnet_id = aws_subnet.subnets["private_1"].id
    route_table_id = aws_route_table.private_1_rt.id

}

resource "aws_route_table" "private_2_rt"{

    vpc_id = aws_vpc.vpc.id

    route {
        cidr_block = "10.0.0.0/16"
        gateway_id = "local"
    }

    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_nat_gateway.rnat.id
    }

    tags = {
        Name = "terraform-gitops-eks"
    }

}

resource "aws_route_table_association" "private_2_a"{

    subnet_id = aws_subnet.subnets["private_2"].id
    route_table_id = aws_route_table.private_2_rt.id

}

# routing componenets (RNAT, Bastion)

resource "aws_nat_gateway" "rnat" {

  vpc_id            = aws_vpc.vpc.id
  availability_mode = "regional"

}

resource "aws_security_group" "bastion_sg" {

    vpc_id = aws_vpc.vpc.id

    ingress{

        description = "user connection to instance"
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]

    }

    egress{
        
        
        description = "connection to the private subnet/resources from bastion"
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]

    }

    tags = {
        Name = "terraform-gitops-eks"
    }

}

resource "aws_instance" "bastion" {

  ami                         = "ami-0931307dcdc2a28c9" # Amazon Linux 2023 (Verify for your region)
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.subnets["public_1"].id # Assumes a public subnet resource
  vpc_security_group_ids      = [aws_security_group.bastion_sg.id]
  key_name                    = "linuxkey" # Assumes you have created a Key Pair
  associate_public_ip_address = true

  tags = {
    Name = "terraform-gitops-eks"
  }

}
