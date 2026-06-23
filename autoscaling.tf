resource "aws_launch_template" "vl_template" {
  name_prefix   = "infravl-template-"
  image_id      = "ami-0c02fb55956c7d316"
  instance_type = "t2.micro"

  network_interfaces {
    associate_public_ip_address = true
    security_groups              = [aws_security_group.vl_sg.id]
  }

  user_data = base64encode(local.user_data_script)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "InfraVL-ASG-Instance"
    }
  }
}

resource "aws_autoscaling_group" "vl_asg" {
  name                = "infravl-asg"
  min_size            = 1
  max_size            = 4
  desired_capacity    = 1
  vpc_zone_identifier = [aws_subnet.public_subnet.id]

  launch_template {
    id      = aws_launch_template.vl_template.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "InfraVL-ASG-Instance"
    propagate_at_launch = true
  }
}

resource "aws_autoscaling_policy" "scale_up" {
  name                   = "infravl-scale-up"
  scaling_adjustment     = 1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 120
  autoscaling_group_name = aws_autoscaling_group.vl_asg.name
}

resource "aws_autoscaling_policy" "scale_down" {
  name                   = "infravl-scale-down"
  scaling_adjustment     = -1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 120
  autoscaling_group_name = aws_autoscaling_group.vl_asg.name
}

resource "aws_cloudwatch_metric_alarm" "cpu_alto" {
  alarm_name          = "infravl-cpu-alto"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 70
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn, aws_sns_topic.infravl_alertas.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.vl_asg.name
  }
}

resource "aws_cloudwatch_metric_alarm" "cpu_bajo" {
  alarm_name          = "infravl-cpu-bajo"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 20
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.vl_asg.name
  }
}