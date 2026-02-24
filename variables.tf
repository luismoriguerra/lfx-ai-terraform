# -----------------------------------------------------------------------------
# General
# -----------------------------------------------------------------------------
variable "project" {
  description = "Project name used as resource prefix"
  type        = string
  default     = "lfx-ai"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-2"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.region))
    error_message = "Region must be a valid AWS region identifier (e.g., us-east-2)."
  }
}

# -----------------------------------------------------------------------------
# VPC
# -----------------------------------------------------------------------------
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# -----------------------------------------------------------------------------
# RDS
# -----------------------------------------------------------------------------
variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.medium"
}

variable "db_name" {
  description = "Database name"
  type        = string
  default     = "ai"
}

variable "db_username" {
  description = "Database master username"
  type        = string
  default     = "ai"
}

# -----------------------------------------------------------------------------
# ECS
# -----------------------------------------------------------------------------
variable "ecs_cpu" {
  description = "CPU units for the ECS task (1024 = 1 vCPU)"
  type        = number
  default     = 2048
}

variable "ecs_memory" {
  description = "Memory (MB) for the ECS task"
  type        = number
  default     = 4096
}

variable "container_port" {
  description = "Port the AgentOS container listens on"
  type        = number
  default     = 7777
}

variable "desired_count" {
  description = "Number of ECS tasks to run"
  type        = number
  default     = 1
}

variable "use_nat_gateway" {
  description = "Create a NAT gateway (set to false to use public subnets for ECS instead)"
  type        = bool
  default     = false
}

variable "ecs_execution_role_arn" {
  description = "ARN of an existing ECS task execution role. If empty, a new role is created (requires iam:CreateRole)."
  type        = string
  default     = ""
}

variable "ecs_task_role_arn" {
  description = "ARN of an existing ECS task role. If empty, a new role is created (requires iam:CreateRole)."
  type        = string
  default     = ""
}

# -----------------------------------------------------------------------------
# App secrets (passed via TF_VAR_* env vars from the Makefile)
# -----------------------------------------------------------------------------
variable "os_security_key" {
  description = "AgentOS security key"
  type        = string
  sensitive   = true
}

variable "snowflake_host" {
  description = "Snowflake host"
  type        = string
  default     = ""
}

variable "snowflake_account" {
  description = "Snowflake account"
  type        = string
  default     = ""
}

variable "snowflake_warehouse" {
  description = "Snowflake warehouse"
  type        = string
  default     = ""
}

variable "snowflake_role" {
  description = "Snowflake role"
  type        = string
  default     = ""
}

variable "snowflake_user" {
  description = "Snowflake user"
  type        = string
  default     = ""
}

variable "copilot_database_url" {
  description = "Data Copilot database URL"
  type        = string
  sensitive   = true
  default     = ""
}

variable "lf_copilot_dev_db_url" {
  description = "LF Copilot dev database URL"
  type        = string
  sensitive   = true
  default     = ""
}

variable "tinybird_token" {
  description = "TinyBird sales lead generation token"
  type        = string
  sensitive   = true
  default     = ""
}

variable "github_token" {
  description = "GitHub API token"
  type        = string
  sensitive   = true
  default     = ""
}

variable "exa_api_key" {
  description = "Exa search API key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "openai_api_key" {
  description = "OpenAI API key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "apollo_api_key" {
  description = "Apollo API key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "clearbit_api_key" {
  description = "Clearbit API key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "obot_api_key" {
  description = "Obot MCP API key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "salesforce_client_id" {
  description = "Salesforce client ID"
  type        = string
  default     = ""
}

variable "salesforce_client_secret" {
  description = "Salesforce client secret"
  type        = string
  sensitive   = true
  default     = ""
}

variable "salesforce_domain" {
  description = "Salesforce domain"
  type        = string
  default     = ""
}

variable "auth0_issuer" {
  description = "Auth0 issuer URL"
  type        = string
  default     = ""
}

variable "auth0_client_id" {
  description = "Auth0 client ID"
  type        = string
  default     = ""
}

variable "auth0_client_secret" {
  description = "Auth0 client secret"
  type        = string
  sensitive   = true
  default     = ""
}

variable "api_gw_api_url" {
  description = "LFX API Gateway URL"
  type        = string
  default     = ""
}

variable "google_service_account_json" {
  description = "Base64-encoded Google service account JSON"
  type        = string
  sensitive   = true
  default     = ""
}

variable "langwatch_api_key" {
  description = "LangWatch API key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "browserbase_api_key" {
  description = "Browserbase API key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "browserbase_project_id" {
  description = "Browserbase project ID"
  type        = string
  default     = ""
}

variable "ses_smtp_username" {
  description = "SES SMTP username"
  type        = string
  default     = ""
}

variable "ses_smtp_password" {
  description = "SES SMTP password"
  type        = string
  sensitive   = true
  default     = ""
}

variable "ses_sender_email" {
  description = "SES sender email address"
  type        = string
  default     = ""
}

variable "hubspot_access_token" {
  description = "HubSpot access token"
  type        = string
  sensitive   = true
  default     = ""
}
