mock_provider "aws" {
  override_resource {
    target          = aws_lb.web
    override_during = plan
    values = { arn = "arn:aws:elasticloadbalancing:us-west-2:123456789012:loadbalancer/app/dev/1234567890abcdef" }
  }
  override_resource {
    target          = aws_lb_target_group.web
    override_during = plan
    values = { arn = "arn:aws:elasticloadbalancing:us-west-2:123456789012:targetgroup/web/1234567890abcdef" }
  }
  override_resource {
    target          = aws_lb_target_group.api
    override_during = plan
    values = { arn = "arn:aws:elasticloadbalancing:us-west-2:123456789012:targetgroup/api/1234567890abcdef" }
  }
  override_resource {
    target          = aws_lb_listener.https
    override_during = plan
    values = { arn = "arn:aws:elasticloadbalancing:us-west-2:123456789012:listener/app/dev/1234567890abcdef/1234567890abcdef" }
  }
}
variables {
  vpc_id = "vpc-0123456789abcdef0"
  subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1", "subnet-0123456789abcdef2"]
  client_cidr = "10.42.0.0/16"
  target_sg_id = "sg-0123456789abcdef0"
  certificate_arn = "arn:aws:acm:us-west-2:123456789012:certificate/12345678-1234-1234-1234-123456789012"
  web_targets = { a = "10.42.11.10", b = "10.42.12.10", c = "10.42.13.10" }
  api_targets = { a = "10.42.11.20", b = "10.42.12.20", c = "10.42.13.20" }
}
run "network_contract" {
  command = plan
  assert {
    condition = (aws_lb.web.internal && aws_lb.web.load_balancer_type == "application" &&
      length(aws_lb.web.subnets) == 3 &&
      aws_vpc_security_group_ingress_rule.client_https.from_port == 443 &&
      aws_vpc_security_group_ingress_rule.client_https.cidr_ipv4 == var.client_cidr &&
      aws_vpc_security_group_egress_rule.target.referenced_security_group_id == var.target_sg_id &&
      aws_vpc_security_group_ingress_rule.target.from_port == 80)
    error_message = "Expected internal three-subnet ALB and scoped front/back-end rules."
  }
}
run "routing_contract" {
  command = plan
  assert {
    condition = (aws_lb_listener.https.protocol == "HTTPS" && aws_lb_listener.https.port == 443 &&
      aws_lb_listener.https.certificate_arn == var.certificate_arn &&
      aws_lb_listener.https.default_action[0].target_group_arn == aws_lb_target_group.web.arn &&
      aws_lb_listener_rule.api.listener_arn == aws_lb_listener.https.arn &&
      aws_lb_listener_rule.api.priority == 10 &&
      aws_lb_listener_rule.api.action[0].target_group_arn == aws_lb_target_group.api.arn &&
      one(one(one(aws_lb_listener_rule.api.condition).path_pattern).values) == "/api/*")
    error_message = "Expected HTTPS, default web group and priority-10 path routing to API."
  }
}
run "target_contract" {
  command = plan
  assert {
    condition = (aws_lb_target_group.web.target_type == "ip" && aws_lb_target_group.api.target_type == "ip" &&
      aws_lb_target_group.web.health_check[0].path == "/health" && aws_lb_target_group.api.health_check[0].path == "/health" &&
      aws_lb_target_group.web.health_check[0].matcher == "200" && aws_lb_target_group.api.health_check[0].matcher == "200" &&
      length(aws_lb_target_group_attachment.web) == 3 && length(aws_lb_target_group_attachment.api) == 3 &&
      alltrue([for x in aws_lb_target_group_attachment.web : x.target_group_arn == aws_lb_target_group.web.arn]) &&
      alltrue([for x in aws_lb_target_group_attachment.api : x.target_group_arn == aws_lb_target_group.api.arn]))
    error_message = "Expected two separate IP groups, three attachments each and independent health checks."
  }
}
