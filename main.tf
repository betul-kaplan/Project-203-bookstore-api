terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
      version = "6.32.1"
    }
    github = {
      source = "integrations/github"
      version = "6.11.1"
    }
  }
}

provider "aws" {
  # Configuration options
  region = "us-east-1"
}

provider "github" {
  # Configuration options
  token = data.aws_ssm_parameter.name.value
}

data "aws_ssm_parameter" "name" {
  name = "betul-token"
}

variable "key-name" {
  default = "your-aws-key-name"
}

variable "git-user-name" {
  default = "betul-kaplan"
}

resource "github_repository" "myrepo" {
  name = "bookstore-api-app"
  visibility = "public"
  description = "managed by Terraform"
  auto_init = true
}

resource "github_branch_default" "mydefaultbranch" {
    branch = "main"
    repository = github_repository.myrepo.name
}

variable "files" {
    default = ["bookstore-api.py", "requirements.txt", "Dockerfile", "docker-compose.yml"]
}

resource "github_repository_file" "app-files" {
  for_each = toset(var.files)
  file = each.value
  content = file(each.value)
  repository = github_repository.myrepo.name
  branch = github_branch_default.mydefaultbranch.branch
  commit_message = "Add app files"
  overwrite_on_create = true
}

resource "aws_security_group" "tf-docker-sg" {
    name = "docker-sec-gr-203-CH11tr"
    tags = {
        Name = "project-203-docker"
    }
    ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    ingress {
        from_port = 80
        to_port = 80
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = -1
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_instance" "tf-docker-ec2" {
    ami = "ami-0f3caa1cf4417e51b"   # Amazon Linux 2023 AMI 
    instance_type = "t3.micro"
    key_name = var.key-name
    vpc_security_group_ids = [ aws_security_group.tf-docker-sg.id ]
    tags = {
      Name = "Web Server of Bookstore"
    }
    user_data = templatefile("user-data.sh", { user-data-git-token = data.aws_ssm_parameter.name.value, user-data-git-user-name = var.git-user-name })

    depends_on = [ github_repository.myrepo, github_repository_file.app-files ]

}

output "webserver-url" {
  value = "http://${aws_instance.tf-docker-ec2.public_ip}"
}




