resource "aws_sns_topic" "infravl_alertas" {
  name = "infravl-alertas"

  tags = {
    Name = "InfraVL-Alertas"
  }
}

resource "aws_sns_topic_subscription" "email_alerta" {
  topic_arn = aws_sns_topic.infravl_alertas.arn
  protocol  = "email"
  endpoint  = var.email_notificaciones
}

variable "email_notificaciones" {
  description = "Email donde recibir las alertas de InfraVL"
  type        = string
}