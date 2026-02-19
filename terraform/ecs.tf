resource "aws_ecs_cluster" "main" {
  name = "strapi-cluster"
}

resource "aws_security_group" "ecs" {
  vpc_id = aws_vpc.main.id

  ingress {
    from_port   = 1337
    to_port     = 1337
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

resource "aws_ecs_task_definition" "app" {
  family                   = "strapi-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu    = "512"
  memory = "1024"

  # existing role already in account
  execution_role_arn = "arn:aws:iam::811738710312:role/ecs_fargate_taskRole"

  container_definitions = jsonencode([{
    name  = "strapi"
    image = "${data.aws_ecr_repository.repo.repository_url}:latest"

    portMappings = [{
      containerPort = 1337
      hostPort      = 1337
    }]

    environment = [
      { name = "NODE_ENV", value = "production" },
      { name = "APP_KEYS", value = "appKey1,appKey2,appKey3,appKey4" },
      { name = "API_TOKEN_SALT", value = "randomSalt123" },
      { name = "ADMIN_JWT_SECRET", value = "superSecretAdmin" },
      { name = "JWT_SECRET", value = "superSecretJwt" }
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = "/ecs/strapi"
        awslogs-region        = "us-east-1"
        awslogs-stream-prefix = "ecs"
      }
    }

    essential = true
  }])
}

resource "aws_ecs_service" "app" {
  name            = "strapi-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = aws_subnet.public[*].id
    assign_public_ip = true
    security_groups  = [aws_security_group.ecs.id]
  }
}

