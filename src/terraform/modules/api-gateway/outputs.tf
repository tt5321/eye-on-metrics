output "api_endpoint" {
  value = "${aws_apigatewayv2_api.metrics.api_endpoint}/metrics"
}