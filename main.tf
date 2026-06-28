provider "aws" {
  region = var.aws_region
}

data "aws_vpc" "main" {
  filter {
    name   = "tag:Name"
    values = [var.vpc_name]
  }
}

data "aws_subnet" "public1" {
  filter {
    name   = "tag:Name"
    values = [var.public_subnet1_name]
  }
}

data "aws_subnet" "public2" {
  filter {
    name   = "tag:Name"
    values = [var.public_subnet2_name]
  }
}

data "aws_security_group" "ssh" {
  name = var.ssh_sg_name
}

data "aws_security_group" "http" {
  name = var.http_sg_name
}

data "aws_security_group" "lb_http" {
  name = var.lb_sg_name
}

data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

locals {
  blue_user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y httpd
    echo "<h1>Blue Environment</h1>" > /var/www/html/index.html
    systemctl start httpd
    systemctl enable httpd
  EOF

  green_user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y httpd
    echo "<h1>Green Environment</h1>" > /var/www/html/index.html
    systemctl start httpd
    systemctl enable httpd
  EOF
}

resource "aws_lb" "main" {
  name               = var.load_balancer_name
  internal           = false
  load_balancer_type = "application"
  security_groups    = [data.aws_security_group.lb_http.id]
  subnets            = [data.aws_subnet.public1.id, data.aws_subnet.public2.id]

  tags = {
    Name        = var.load_balancer_name
    Environment = "blue-green"
  }
}

resource "aws_lb_target_group" "blue" {
  name     = var.blue_target_group_name
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.main.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name        = var.blue_target_group_name
    Environment = "blue"
  }
}

resource "aws_lb_target_group" "green" {
  name     = var.green_target_group_name
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.main.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name        = var.green_target_group_name
    Environment = "green"
  }
}

resource "aws_lb_listener" "main" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "forward"
    forward {
      target_group {
        arn    = aws_lb_target_group.blue.arn
        weight = var.blue_weight
      }
      target_group {
        arn    = aws_lb_target_group.green.arn
        weight = var.green_weight
      }
    }
  }
}

resource "aws_launch_template" "blue" {
  name                   = var.blue_launch_template_name
  image_id               = data.aws_ami.amazon_linux_2.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  vpc_security_group_ids = [data.aws_security_group.ssh.id, data.aws_security_group.http.id]
  user_data              = base64encode(local.blue_user_data)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = var.blue_launch_template_name
      Environment = "blue"
    }
  }

  tags = {
    Name        = var.blue_launch_template_name
    Environment = "blue"
  }
}

resource "aws_launch_template" "green" {
  name                   = var.green_launch_template_name
  image_id               = data.aws_ami.amazon_linux_2.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  vpc_security_group_ids = [data.aws_security_group.ssh.id, data.aws_security_group.http.id]
  user_data              = base64encode(local.green_user_data)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = var.green_launch_template_name
      Environment = "green"
    }
  }

  tags = {
    Name        = var.green_launch_template_name
    Environment = "green"
  }
}

resource "aws_autoscaling_group" "blue" {
  name                = var.blue_asg_name
  vpc_zone_identifier = [data.aws_subnet.public1.id, data.aws_subnet.public2.id]
  target_group_arns   = [aws_lb_target_group.blue.arn]
  health_check_type   = "ELB"
  min_size            = 1
  max_size            = 3
  desired_capacity    = 1

  launch_template {
    id      = aws_launch_template.blue.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = var.blue_asg_name
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = "blue"
    propagate_at_launch = true
  }
}

resource "aws_autoscaling_group" "green" {
  name                = var.green_asg_name
  vpc_zone_identifier = [data.aws_subnet.public1.id, data.aws_subnet.public2.id]
  target_group_arns   = [aws_lb_target_group.green.arn]
  health_check_type   = "ELB"
  min_size            = 1
  max_size            = 3
  desired_capacity    = 1

  launch_template {
    id      = aws_launch_template.green.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = var.green_asg_name
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = "green"
    propagate_at_launch = true
  }
}
