terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

module "network" {
  source = "./modules/network"
  project_name = var.project_name
}

provider "aws" {
  region     = "us-east-1"
  access_key = "**"
  secret_key = "***/HAca"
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
  subnet_id              = module.network.subnet_id
  vpc_security_group_ids = [module.network.security_group_id]

  tags = {
    Name = "${var.project_name}-app-server"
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
    Name = var.project_name
  }

  depends_on = [module.network.internet_gateway_id]
}