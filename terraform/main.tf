# Wire together four focused modules: network, ecr, logging, ecs, s3.

module "network" {
  source                    = "./modules/network"
  collector_service_name    = var.collector_service_name
  aggregator_service_name   = var.aggregator_service_name
  aggregator_container_port = var.aggregator_container_port
  dashboard_service_name    = var.dashboard_service_name
  dashboard_container_port  = var.dashboard_container_port
}

module "ecr" {
  source                     = "./modules/ecr"
  repository_collector_name  = var.repository_collector_name
  repository_aggregator_name = var.repository_aggregator_name
  repository_dashboard_name  = var.repository_dashboard_name
}

module "logging" {
  source                  = "./modules/logging"
  collector_service_name  = var.collector_service_name
  aggregator_service_name = var.aggregator_service_name
  dashboard_service_name  = var.dashboard_service_name
  retention_in_days       = var.log_retention_days
}

# Reuse an existing IAM role for ECS tasks
data "aws_iam_role" "lab_role" {
  name = "LabRole"
}

module "ecs" {
  source                        = "./modules/ecs"
  cluster_name                  = var.ecs_cluster_name
  collector_service_name        = var.collector_service_name
  aggregator_service_name       = var.aggregator_service_name
  dashboard_service_name        = var.dashboard_service_name
  aggregator_listener_id        = module.lb.aggregator_listener_id
  collector_image               = "${module.ecr.collector_repository_url}:latest"
  aggregator_image              = "${module.ecr.aggregator_repository_url}:latest"
  dashboard_image               = "${module.ecr.dashboard_repository_url}:latest"
  aggregator_container_port     = var.aggregator_container_port
  dashboard_container_port      = var.dashboard_container_port
  collector_log_group_name      = module.logging.collector_log_group_name
  aggregator_log_group_name     = module.logging.aggregator_log_group_name
  dashboard_log_group_name      = module.logging.dashboard_log_group_name
  redis_log_group_name          = module.logging.redis_log_group_name
  collector_ecs_count           = var.collector_ecs_count
  aggregator_ecs_count          = var.aggregator_ecs_count
  dashboard_ecs_count           = var.dashboard_ecs_count
  aggregator_alb_dns            = module.lb.aggregator_alb_dns
  subnet_ids                    = module.network.subnet_ids
  collector_security_group_ids  = [module.network.collector_security_group_id]
  aggregator_security_group_ids = [module.network.aggregator_security_group_id]
  dashboard_security_group_ids  = [module.network.dashboard_security_group_id]
  aggregator_tg_arn             = module.lb.aggregator_tg_arn
  execution_role_arn            = data.aws_iam_role.lab_role.arn
  task_role_arn                 = data.aws_iam_role.lab_role.arn
  region                        = var.aws_region

  depends_on = [
    docker_registry_image.collector,
    docker_registry_image.aggregator,
    docker_registry_image.dashboard
  ]
}

module "lb" {
  source                    = "./modules/lb"
  aggregator_service_name   = var.aggregator_service_name
  vpc_id                    = module.network.vpc_id
  subnet_ids                = module.network.subnet_ids
  alb_security_group_ids    = [module.network.alb_security_group_id]
  aggregator_container_port = var.aggregator_container_port
}

// Build & push the Go app image into ECR
resource "docker_image" "collector" {
  # Use the URL from the ecr module, and tag it "latest"
  name = "${module.ecr.collector_repository_url}:latest"

  build {
    # relative path from terraform/ → src/
    context = "../collector/"
    # Dockerfile defaults to "Dockerfile" in that context
  }
}

resource "docker_registry_image" "collector" {
  # this will push :latest → ECR
  name = docker_image.collector.name
  depends_on = [docker_image.collector]
}

resource "docker_image" "aggregator" {
  # Use the URL from the ecr module, and tag it "latest"
  name = "${module.ecr.aggregator_repository_url}:latest"

  build {
    # relative path from terraform/ → src/
    context = "../aggregator/"
    # Dockerfile defaults to "Dockerfile" in that context
  }
}

resource "docker_registry_image" "aggregator" {
  # this will push :latest → ECR
  name = docker_image.aggregator.name
  depends_on = [docker_image.aggregator]
}

resource "docker_image" "dashboard" {
  # Use the URL from the ecr module, and tag it "latest"
  name = "${module.ecr.dashboard_repository_url}:latest"

  build {
    # relative path from terraform/ → src/
    context = "../dashboard/"
    # Dockerfile defaults to "Dockerfile" in that context
  }
}

resource "docker_registry_image" "dashboard" {
  # this will push :latest → ECR
  name = docker_image.dashboard.name 
  depends_on = [docker_image.dashboard]
}