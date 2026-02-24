# -----------------------------------------------------------------------------
# Application secrets -- single JSON secret with all env vars
# Values come from TF_VAR_* environment variables set by the Makefile
# -----------------------------------------------------------------------------
resource "aws_secretsmanager_secret" "app_secrets" {
  name                    = "${local.prefix}/app-secrets"
  description             = "Application environment variables for ${local.prefix}"
  recovery_window_in_days = 7

  tags = { Name = "${local.prefix}-app-secrets" }
}

resource "aws_secretsmanager_secret_version" "app_secrets" {
  secret_id = aws_secretsmanager_secret.app_secrets.id
  secret_string = jsonencode({
    OS_SECURITY_KEY                      = var.os_security_key
    SNOWFLAKE_HOST                       = var.snowflake_host
    SNOWFLAKE_ACCOUNT                    = var.snowflake_account
    SNOWFLAKE_WAREHOUSE                  = var.snowflake_warehouse
    SNOWFLAKE_ROLE                       = var.snowflake_role
    SNOWFLAKE_USER                       = var.snowflake_user
    COPILOT_DATABASE_URL                 = var.copilot_database_url
    LF_COPILOT_DEV_DB_URL                = var.lf_copilot_dev_db_url
    TINYBIRD_SALES_LEAD_GENERATION_TOKEN = var.tinybird_token
    GITHUB_TOKEN                         = var.github_token
    EXA_API_KEY                          = var.exa_api_key
    OPENAI_API_KEY                       = var.openai_api_key
    APOLLO_API_KEY                       = var.apollo_api_key
    CLEARBIT_API_KEY                     = var.clearbit_api_key
    OBOT_API_KEY                         = var.obot_api_key
    SALESFORCE_CLIENT_ID                 = var.salesforce_client_id
    SALESFORCE_CLIENT_SECRET             = var.salesforce_client_secret
    SALESFORCE_DOMAIN                    = var.salesforce_domain
    AUTH0_ISSUER                         = var.auth0_issuer
    AUTH0_CLIENT_ID                      = var.auth0_client_id
    AUTH0_CLIENT_SECRET                  = var.auth0_client_secret
    API_GW_API_URL                       = var.api_gw_api_url
    GOOGLE_SERVICE_ACCOUNT_JSON          = var.google_service_account_json
    LANGWATCH_API_KEY                    = var.langwatch_api_key
    BROWSERBASE_API_KEY                  = var.browserbase_api_key
    BROWSERBASE_PROJECT_ID               = var.browserbase_project_id
    SES_SMTP_USERNAME                    = var.ses_smtp_username
    SES_SMTP_PASSWORD                    = var.ses_smtp_password
    SES_SENDER_EMAIL                     = var.ses_sender_email
    HUBSPOT_ACCESS_TOKEN                 = var.hubspot_access_token
  })
}
