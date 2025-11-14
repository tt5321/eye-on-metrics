# ECS Cluster
resource "aws_ecs_cluster" "this" {
  name = "${var.cluster_name}-cluster"
}

# Task Definition
resource "aws_ecs_task_definition" "collector" {
  family                   = "${var.collector_service_name}-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.cpu
  memory                   = var.memory

  execution_role_arn = var.execution_role_arn
  task_role_arn      = var.task_role_arn

  container_definitions = jsonencode([{
    name      = "${var.collector_service_name}-container"
    image     = var.collector_image
    essential = true

    environment = [
      {
        name  = "AGGREGATOR_URL"
        value = var.aggregator_alb_dns
      },
      {
        name  = "COLLECT_INTERVAL"
        value = var.collect_interval
      },
      {
        name  = "BATCH_SIZE"
        value = var.batch_size
      }
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = var.collector_log_group_name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "aggregator" {
  family                   = "${var.aggregator_service_name}-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.cpu
  memory                   = var.memory

  execution_role_arn = var.execution_role_arn
  task_role_arn      = var.task_role_arn

  container_definitions = jsonencode([{
    name      = "${var.aggregator_service_name}-container"
    image     = var.aggregator_image
    essential = true

    portMappings = [{
      containerPort = var.aggregator_container_port
    }]

    dependsOn = [{ containerName = "redis", condition = "START" }]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = var.aggregator_log_group_name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  },
  {
    name  = "redis"
    image = "redis:7.0"
    essential = true
    portMappings = [{ containerPort = 6379 }]    
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = var.redis_log_group_name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "dashboard" {
  family                   = "${var.dashboard_service_name}-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.cpu
  memory                   = var.memory

  execution_role_arn = var.execution_role_arn
  task_role_arn      = var.task_role_arn

  container_definitions = jsonencode([{
    name      = "${var.dashboard_service_name}-container"
    image     = var.dashboard_image
    essential = true

    portMappings = [{
      containerPort = var.dashboard_container_port
    }]

    environment = [
      {
        name  = "AGGREGATOR_URL"
        value = "http://${var.aggregator_alb_dns}:${var.aggregator_container_port}"  # ALB DNS
      }
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = var.dashboard_log_group_name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])
}

# ECS Service
resource "aws_ecs_service" "collector" {
  name            = var.collector_service_name
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.collector.arn
  desired_count   = var.collector_ecs_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets         = var.subnet_ids
    security_groups = var.collector_security_group_ids
    assign_public_ip = true
  }
}

resource "aws_ecs_service" "aggregator" {
  name            = var.aggregator_service_name
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.aggregator.arn
  desired_count   = var.aggregator_ecs_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets         = var.subnet_ids
    security_groups = var.aggregator_security_group_ids
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = var.aggregator_tg_arn
    container_name   = "${var.aggregator_service_name}-container"
    container_port   = var.aggregator_container_port
  }

  depends_on = [var.aggregator_listener_id]
}

resource "aws_ecs_service" "dashboard" {
  name            = var.dashboard_service_name
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.dashboard.arn
  desired_count   = var.dashboard_ecs_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets         = var.subnet_ids
    security_groups = var.dashboard_security_group_ids
    assign_public_ip = true
  }
}