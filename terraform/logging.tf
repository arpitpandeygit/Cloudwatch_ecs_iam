resource "aws_cloudwatch_log_group" "ecs" {
  name = "/ecs/strapi"

  lifecycle {
    ignore_changes = all
  }
}

