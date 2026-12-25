variable "aws_region" {
  default = "us-west-2"
}

variable "project_name" {
  default = "flask-express"
}

variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

variable "public_subnets" {
  default = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]
}

variable "flask_cpu" {
  default = 256
}

variable "flask_memory" {
  default = 512
}

variable "express_cpu" {
  default = 256
}

variable "express_memory" {
  default = 512
}

variable "desired_count" {
  default = 1
}
