variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
}

variable "vpc_name" {
  description = "Name tag of the existing VPC"
  type        = string
}

variable "public_subnet1_name" {
  description = "Name tag of the first existing public subnet"
  type        = string
}

variable "public_subnet2_name" {
  description = "Name tag of the second existing public subnet"
  type        = string
}

variable "ssh_sg_name" {
  description = "Name of the existing security group for SSH access"
  type        = string
}

variable "http_sg_name" {
  description = "Name of the existing security group for HTTP access to EC2 instances"
  type        = string
}

variable "lb_sg_name" {
  description = "Name of the existing security group for HTTP access to the load balancer"
  type        = string
}

variable "load_balancer_name" {
  description = "Name of the Application Load Balancer"
  type        = string
}

variable "blue_target_group_name" {
  description = "Name of the Blue target group"
  type        = string
}

variable "green_target_group_name" {
  description = "Name of the Green target group"
  type        = string
}

variable "blue_asg_name" {
  description = "Name of the Blue Auto Scaling group"
  type        = string
}

variable "green_asg_name" {
  description = "Name of the Green Auto Scaling group"
  type        = string
}

variable "blue_launch_template_name" {
  description = "Name of the Blue launch template"
  type        = string
}

variable "green_launch_template_name" {
  description = "Name of the Green launch template"
  type        = string
}

variable "blue_weight" {
  description = "Traffic weight for the Blue target group"
  type        = number
}

variable "green_weight" {
  description = "Traffic weight for the Green target group"
  type        = number
}

variable "instance_type" {
  description = "EC2 instance type for the Auto Scaling groups"
  type        = string
  default     = "t2.micro"
}

variable "key_name" {
  description = "SSH key pair name for EC2 instance access"
  type        = string
  default     = null
}
