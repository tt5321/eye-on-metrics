locals {
  services_with_alb = {
    for name, config in var.services : name => config 
    if lookup(config, "has_alb", false)
  }

  service_environments = {
    collector = {
      API_GATEWAY_URL  = module.api_gateway.api_endpoint
      COLLECT_INTERVAL = var.collect_interval
      BATCH_SIZE       = var.batch_size
    }
    aggregator = {
      REDIS_CLUSTER_ENDPOINT      = module.redis.endpoint
      REDIS_CLUSTER_PORT          = module.redis.port
      METRIC_SQS_URL              = module.sqs.queue_url
      AGGREGATOR_GET_METRIC_LIMIT = var.aggregator_get_metric_limit
      AGGREGATOR_PER_WORKER       = var.aggregator_per_worker
      REDIS_MODE                  = var.redis_num_node_groups > 1 ? "cluster" : "single"
    }
    dashboard = {
      AGGREGATOR_URL = "http://${module.alb.alb_dns_names["aggregator"]}:${var.services["aggregator"].container_port}"
    }
  }
}

data "aws_iam_role" "lab_role" {
  name = "LabRole"
}


# Network
module "network" {
  source       = "./modules/network"
  project_name = var.project_name
  services     = var.services
}

# ECR
module "ecr" {
  source        = "./modules/ecr"
  project_name  = var.project_name
  service_names = keys(var.services)
}


# Logging
module "logging" {
  source            = "./modules/logging"
  project_name      = var.project_name
  service_names     = keys(var.services)
  retention_in_days = var.log_retention_days
}

# SQS
module "sqs" {
  source       = "./modules/sqs"
  project_name = var.project_name
}

# API Gateway
module "api_gateway" {
  source             = "./modules/api-gateway"
  project_name       = var.project_name
  sqs_queue_url      = module.sqs.queue_url
  sqs_queue_arn      = module.sqs.queue_arn
  execution_role_arn = data.aws_iam_role.lab_role.arn
}

# Redis
module "redis" {
  source                  = "./modules/redis"
  project_name            = var.project_name
  vpc_id                  = module.network.vpc_id
  subnet_ids              = module.network.subnet_ids
  redis_security_group_id = module.network.redis_security_group_id
  node_type               = var.redis_node_type
  num_node_groups         = var.redis_num_node_groups
  replicas_per_node_group = var.redis_replicas_per_node_group
}

# ALB
module "alb" {
  source                 = "./modules/alb"
  project_name           = var.project_name
  vpc_id                 = module.network.vpc_id
  subnet_ids             = module.network.subnet_ids
  services               = local.services_with_alb
  alb_security_group_ids = module.network.alb_security_group_ids
}

# ECS Cluster
module "ecs_cluster" {
  source       = "./modules/ecs-cluster"
  project_name = var.project_name
}

# ECS Services
module "ecs_service" {
  source   = "./modules/ecs-service"
  for_each = var.services

  project_name       = var.project_name
  service_name       = each.key
  service_config     = each.value
  cluster_id         = module.ecs_cluster.cluster_id
  cluster_name       = module.ecs_cluster.cluster_name
  image              = "${module.ecr.repository_urls[each.key]}:latest"
  log_group_name     = module.logging.log_group_names[each.key]
  subnet_ids         = module.network.subnet_ids
  security_group_ids = [module.network.service_security_group_ids[each.key]]
  execution_role_arn = data.aws_iam_role.lab_role.arn
  task_role_arn      = data.aws_iam_role.lab_role.arn
  region             = var.aws_region
  target_group_arn   = lookup(each.value, "has_alb", false) ? module.alb.target_group_arns[each.key] : null
  listener_id        = lookup(each.value, "has_alb", false) ? module.alb.listener_ids[each.key] : null
  environment        = local.service_environments[each.key]

  depends_on = [
    docker_registry_image.services,
    module.redis,
    module.sqs,
    module.alb
  ]
}

# Docker Build & Push
resource "docker_image" "services" {
  for_each = var.services
  name     = "${module.ecr.repository_urls[each.key]}:latest"

  build {
    context = "../${each.key}/"
  }
}

resource "docker_registry_image" "services" {
  for_each   = var.services
  name       = docker_image.services[each.key].name
  depends_on = [docker_image.services]
}