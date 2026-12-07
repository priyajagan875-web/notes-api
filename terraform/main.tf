terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
 
provider "aws" {
  region = "ap-south-1"
}
 
data "aws_ecr_repository" "notes_api" {
  name = "notes-api"
}
 
data "aws_vpc" "default" {
  default = true
}
 
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}
 
resource "aws_security_group" "notes_api" {
  name   = "notes-api-sg"
  vpc_id = data.aws_vpc.default.id
 
  ingress {
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
 
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
 
resource "aws_cloudwatch_log_group" "notes_api" {
  name              = "/ecs/notes-api"
  retention_in_days = 7
}
 
resource "aws_iam_role" "task_execution" {
  name = "notes-api-task-execution-role"
 
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })
}
 
resource "aws_iam_role_policy_attachment" "task_execution" {
  role       = aws_iam_role.task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}
 
resource "aws_ecs_cluster" "main" {
  name = "notes-api-cluster"
}
 
resource "aws_ecs_task_definition" "notes_api" {
  family                   = "notes-api"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 512
  execution_role_arn       = aws_iam_role.task_execution.arn
 
  container_definitions = jsonencode([{
    name         = "notes-api"
    image        = "${data.aws_ecr_repository.notes_api.repository_url}:latest"
    essential    = true
    portMappings = [{ containerPort = 5000 }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.notes_api.name
        "awslogs-region"        = "ap-south-1"
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])
}
 
resource "aws_ecs_service" "notes_api" {
  name            = "notes-api-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.notes_api.arn
  desired_count   = 1
  launch_type     = "FARGATE"
 
  network_configuration {
    subnets          = data.aws_subnets.default.ids
    security_groups  = [aws_security_group.notes_api.id]
    assign_public_ip = true
  }
}