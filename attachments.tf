resource "aws_lb_target_group_attachment" "web" {
  for_each         = var.web_targets
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = each.value
  port             = 80
}

resource "aws_lb_target_group_attachment" "api" {
  for_each         = var.api_targets
  target_group_arn = aws_lb_target_group.api.arn
  target_id        = each.value
  port             = 80
}
