#!/usr/bin/env bash
# Loads AWS credentials from root .env and app secrets from lfx-ai .env,
# then maps them to TF_VAR_* environment variables for Terraform.
# Usage: source load-env.sh

# Resolve script directory (works in both bash and zsh)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-${(%):-%x}}")" && pwd)"
ROOT_ENV="$SCRIPT_DIR/../../.env"
APP_ENV="$SCRIPT_DIR/../lfx-ai/.env"

if [ ! -f "$ROOT_ENV" ]; then
  echo "WARN: Root .env not found at $ROOT_ENV (skipping, not required for deploy)" >&2
fi

if [ ! -f "$APP_ENV" ]; then
  echo "ERROR: App .env not found at $APP_ENV" >&2
  exit 1
fi

# Parse a .env file: skip comments/blanks, strip quotes, export.
# Second arg is an optional comma-separated list of keys to skip.
load_dotenv() {
  local file="$1"
  local skip="${2:-}"
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" || "$line" == \#* ]] && continue
    local key="${line%%=*}"
    local val="${line#*=}"
    val="${val#\"}"
    val="${val%\"}"
    # Skip AWS credential keys from .env so ~/.aws/credentials is used instead
    if [[ -n "$skip" && ",$skip," == *",$key,"* ]]; then
      continue
    fi
    export "$key=$val"
  done < "$file"
}

# 1) Load root .env but skip AWS creds (use ~/.aws/credentials instead)
if [ -f "$ROOT_ENV" ]; then
  load_dotenv "$ROOT_ENV" "AWS_ACCESS_KEY_ID,AWS_SECRET_ACCESS_KEY,AWS_SESSION_TOKEN"
fi

# 2) Load app secrets from lfx-ai .env (skip AWS creds here too)
load_dotenv "$APP_ENV" "AWS_ACCESS_KEY_ID,AWS_SECRET_ACCESS_KEY,AWS_SESSION_TOKEN"

# 3) Map app env vars to TF_VAR_* for Terraform
export TF_VAR_os_security_key="${OS_SECURITY_KEY:-}"
export TF_VAR_snowflake_host="${SNOWFLAKE_HOST:-}"
export TF_VAR_snowflake_account="${SNOWFLAKE_ACCOUNT:-}"
export TF_VAR_snowflake_warehouse="${SNOWFLAKE_WAREHOUSE:-}"
export TF_VAR_snowflake_role="${SNOWFLAKE_ROLE:-}"
export TF_VAR_snowflake_user="${SNOWFLAKE_USER:-}"
export TF_VAR_copilot_database_url="${COPILOT_DATABASE_URL:-}"
export TF_VAR_lf_copilot_dev_db_url="${LF_COPILOT_DEV_DB_URL:-}"
export TF_VAR_tinybird_token="${TINYBIRD_SALES_LEAD_GENERATION_TOKEN:-}"
export TF_VAR_github_token="${GITHUB_TOKEN:-}"
export TF_VAR_exa_api_key="${EXA_API_KEY:-}"
export TF_VAR_openai_api_key="${OPENAI_API_KEY:-}"
export TF_VAR_apollo_api_key="${APOLLO_API_KEY:-}"
export TF_VAR_clearbit_api_key="${CLEARBIT_API_KEY:-}"
export TF_VAR_obot_api_key="${OBOT_API_KEY:-}"
export TF_VAR_salesforce_client_id="${SALESFORCE_CLIENT_ID:-}"
export TF_VAR_salesforce_client_secret="${SALESFORCE_CLIENT_SECRET:-}"
export TF_VAR_salesforce_domain="${SALESFORCE_DOMAIN:-}"
export TF_VAR_auth0_issuer="${AUTH0_ISSUER:-}"
export TF_VAR_auth0_client_id="${AUTH0_CLIENT_ID:-}"
export TF_VAR_auth0_client_secret="${AUTH0_CLIENT_SECRET:-}"
export TF_VAR_api_gw_api_url="${API_GW_API_URL:-}"
export TF_VAR_google_service_account_json="${GOOGLE_SERVICE_ACCOUNT_JSON:-}"
export TF_VAR_langwatch_api_key="${LANGWATCH_API_KEY:-}"
export TF_VAR_browserbase_api_key="${BROWSERBASE_API_KEY:-}"
export TF_VAR_browserbase_project_id="${BROWSERBASE_PROJECT_ID:-}"
export TF_VAR_ses_smtp_username="${SES_SMTP_USERNAME:-}"
export TF_VAR_ses_smtp_password="${SES_SMTP_PASSWORD:-}"
export TF_VAR_ses_sender_email="${SES_SENDER_EMAIL:-}"
export TF_VAR_hubspot_access_token="${HUBSPOT_ACCESS_TOKEN:-}"
