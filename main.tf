terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Create a VPC
resource "aws_vpc" "default_terraform_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "terraform-vpc"
  }
}

# Create Internet Gateway
resource "aws_internet_gateway" "default_igw" {
  vpc_id = aws_vpc.default_terraform_vpc.id

  tags = {
    Name = "terraform-igw"
  }
}

# Create subnet
resource "aws_subnet" "default_subnet" {
  vpc_id                  = aws_vpc.default_terraform_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "terraform-subnet"
  }
}

# Create route table
resource "aws_route_table" "default_rt" {
  vpc_id = aws_vpc.default_terraform_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.default_igw.id
  }

  tags = {
    Name = "terraform-rt"
  }
}

# Associate route table with subnet
resource "aws_route_table_association" "default_rta" {
  subnet_id      = aws_subnet.default_subnet.id
  route_table_id = aws_route_table.default_rt.id
}

# Create security group
resource "aws_security_group" "app_sg" {
  name_prefix = "terraform-sg"
  vpc_id      = aws_vpc.default_terraform_vpc.id

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # PostgreSQL access
  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTP access (caso precise de alguma app web)
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "terraform-sg"
  }
}

provider "aws" {
  region     = "us-east-1"
  access_key = "xxxx"
  secret_key = "yyyy"
}

data "aws_ami" "ubuntu" {
    most_recent = true
    owners      = ["amazon"]

    filter {
        name   = "name"
        values = ["amzn2-ami-hvm-*-x86_64-ebs"]
    }
}

resource "aws_instance" "app_server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.default_subnet.id
  vpc_security_group_ids = [aws_security_group.app_sg.id]

  tags = {
    Name = "learn-terraform"
  }

  user_data = <<-EOF
    #!/bin/bash
    set -ex
    
    # Update system
    sudo yum update -y
    
    # Install Docker
    sudo amazon-linux-extras install docker -y
    
    # Start and enable Docker service
    sudo systemctl start docker
    sudo systemctl enable docker
    
    # Add ec2-user to docker group
    sudo usermod -a -G docker ec2-user
    
    # Install Docker Compose
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
    
    # Wait for Docker to be fully ready
    sleep 10
    
    # Create docker-compose.yml for PostgreSQL
    sudo tee /home/ec2-user/docker-compose.yml > /dev/null <<EOL
version: '3.3'
services:
  postgres:
    image: postgres:15
    container_name: postgres_db
    restart: always
    environment:
      POSTGRES_DB: mydb
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres123
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

volumes:
  postgres_data:
EOL
    
    # Change ownership to ec2-user
    sudo chown ec2-user:ec2-user /home/ec2-user/docker-compose.yml
    
    # Wait a bit more and start PostgreSQL container
    sleep 5
    sudo docker-compose -f /home/ec2-user/docker-compose.yml up -d
  EOF
}

# Criar Elastic IP
resource "aws_eip" "app_eip" {
  instance = aws_instance.app_server.id
  domain   = "vpc"

  tags = {
    Name = "terraform-eip"
  }

  depends_on = [aws_internet_gateway.default_igw]
}

# Output do IP público fixo para conexão
output "instance_public_ip" {
  value = aws_eip.app_eip.public_ip
}

output "postgres_connection_string" {
  value = "postgresql://postgres:postgres123@${aws_eip.app_eip.public_ip}:5432/mydb"
}
