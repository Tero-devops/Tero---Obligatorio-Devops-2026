# Empaqueta el código Python ubicado dentro de src/ del mismo módulo
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/src/ecr_security_monitor.py"
  output_path = "${path.module}/lambda_payload.zip"
}

# Tópico SNS y suscripción por correo para notificaciones de seguridad
resource "aws_sns_topic" "security_alerts" {
  name = "tero-${var.environment}-ecr-security-alerts"
}

resource "aws_sns_topic_subscription" "email_alert" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  for_each  = var.alert_emails
  endpoint  = each.value
}

# Función Lambda de monitoreo continuo de vulnerabilidades
resource "aws_lambda_function" "ecr_monitor" {
  function_name    = "tero-${var.environment}-ecr-security-monitor"
  role             = var.lambda_role_arn
  handler          = "ecr_security_monitor.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.security_alerts.arn
      ECR_REPO_NAME = var.ecr_repo_name
      SERVICES      = join(",", var.services)
    }
  }
}

# 1. Regla programada (Cron cada 24h) para re-escanear las últimas imágenes
resource "aws_cloudwatch_event_rule" "daily_rescan" {
  name                = "tero-${var.environment}-daily-ecr-rescan"
  description         = "Dispara re-escaneo diario de imágenes activas en ECR"
  schedule_expression = "rate(1 day)"
}

resource "aws_cloudwatch_event_target" "trigger_rescan" {
  rule      = aws_cloudwatch_event_rule.daily_rescan.name
  target_id = "LambdaDailyRescan"
  arn       = aws_lambda_function.ecr_monitor.arn
  input     = jsonencode({ "action" = "RESCAN_ALL" })
}

resource "aws_lambda_permission" "allow_cron" {
  statement_id  = "AllowExecutionFromEventBridgeCron"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ecr_monitor.function_name
  principal     = join("", ["events.", "amazonaws", ".com"])
  source_arn    = aws_cloudwatch_event_rule.daily_rescan.arn
}

# 2. Regla por evento: evalúa hallazgos cada vez que ECR termina un escaneo
resource "aws_cloudwatch_event_rule" "ecr_scan_complete" {
  name        = "tero-${var.environment}-ecr-scan-complete"
  description = "Captura resultados de escaneo de imágenes en ECR"
  event_pattern = jsonencode({
    source      = ["aws.ecr"]
    detail-type = ["ECR Image Scan"]
    detail = {
      repository-name = [var.ecr_repo_name]
    }
  })
}

resource "aws_cloudwatch_event_target" "trigger_evaluate" {
  rule      = aws_cloudwatch_event_rule.ecr_scan_complete.name
  target_id = "LambdaEvaluateScan"
  arn       = aws_lambda_function.ecr_monitor.arn
}

resource "aws_lambda_permission" "allow_ecr_event" {
  statement_id  = "AllowExecutionFromEventBridgeECR"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ecr_monitor.function_name
  principal     = join("", ["events.", "amazonaws", ".com"])
  source_arn    = aws_cloudwatch_event_rule.ecr_scan_complete.arn
}
