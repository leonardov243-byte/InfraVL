resource "local_file" "lambda_code" {
  filename = "${path.module}/lambda_function.py"
  content  = <<-PYEOF
import boto3
import os
from datetime import datetime, timedelta

def lambda_handler(event, context):
    cloudwatch = boto3.client('cloudwatch')
    sns = boto3.client('sns')

    response = cloudwatch.get_metric_statistics(
        Namespace='AWS/EC2',
        MetricName='CPUUtilization',
        Dimensions=[
            {'Name': 'AutoScalingGroupName', 'Value': 'infravl-asg'}
        ],
        StartTime=datetime.utcnow() - timedelta(minutes=15),
        EndTime=datetime.utcnow(),
        Period=900,
        Statistics=['Average']
    )

    cpu_promedio = 0
    if response['Datapoints']:
        cpu_promedio = response['Datapoints'][0]['Average']

    mensaje = f"""
Resumen InfraVL - {datetime.utcnow().strftime('%Y-%m-%d %H:%M UTC')}

CPU promedio (ultimos 15 min): {cpu_promedio:.2f}%
Auto Scaling Group: infravl-asg

Este es un resumen automatico generado por Lambda.
"""

    sns.publish(
        TopicArn=os.environ['SNS_TOPIC_ARN'],
        Subject='InfraVL - Resumen periodico',
        Message=mensaje
    )

    return {
        'statusCode': 200,
        'body': f'Resumen enviado. CPU promedio: {cpu_promedio:.2f}%'
    }
PYEOF
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = local_file.lambda_code.filename
  output_path = "${path.module}/lambda_function.zip"
  depends_on  = [local_file.lambda_code]
}

resource "aws_iam_role" "lambda_role" {
  name = "infravl-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "lambda_cloudwatch_policy" {
  name = "infravl-lambda-cloudwatch"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["cloudwatch:GetMetricStatistics"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = aws_sns_topic.infravl_alertas.arn
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_lambda_function" "resumen_periodico" {
  function_name    = "infravl-resumen-periodico"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.12"
  role             = aws_iam_role.lambda_role.arn
  timeout          = 30

  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.infravl_alertas.arn
    }
  }

  tags = {
    Name = "InfraVL-Resumen-Periodico"
  }
}

resource "aws_cloudwatch_event_rule" "cada_15_min" {
  name                = "infravl-cada-15-min"
  description         = "Dispara la Lambda de resumen cada 15 minutos"
  schedule_expression = "rate(15 minutes)"
}

resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.cada_15_min.name
  target_id = "infravl-lambda"
  arn       = aws_lambda_function.resumen_periodico.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.resumen_periodico.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.cada_15_min.arn
}