resource "aws_apigatewayv2_api" "metrics" {
  name          = "${var.project_name}-api"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.metrics.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_apigatewayv2_integration" "sqs" {
  api_id                 = aws_apigatewayv2_api.metrics.id
  integration_type       = "AWS_PROXY"
  integration_subtype    = "SQS-SendMessage"
  credentials_arn        = var.execution_role_arn
  payload_format_version = "1.0"

  request_parameters = {
    "QueueUrl"    = var.sqs_queue_url
    "MessageBody" = "$request.body"
  }
}

resource "aws_apigatewayv2_route" "metrics" {
  api_id    = aws_apigatewayv2_api.metrics.id
  route_key = "POST /metrics"
  target    = "integrations/${aws_apigatewayv2_integration.sqs.id}"
}
