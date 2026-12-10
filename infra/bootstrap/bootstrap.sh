#!/usr/bin/env bash
# One-time setup of an AWS account for this project.
#
# Run it in AWS CloudShell (the >_ icon at the top of the AWS Console). It is
# already logged in to your account and costs nothing. First pick the region
# you want in the console's region menu, then:
#
#   git clone https://github.com/<you>/aws-terraform-demo.git
#   cd aws-terraform-demo
#   bash infra/bootstrap/bootstrap.sh <owner/repo> <alert-email> [monthly-budget-usd]
#
# It creates an S3 bucket for Terraform's state, then applies main.tf next to
# this script: the GitHub login (OIDC), the plan and deploy roles, the image
# registry, an alerts topic and a budget alarm. Terraform shows its plan and
# asks before creating anything. Safe to run again.
set -euo pipefail

usage="Usage: bash infra/bootstrap/bootstrap.sh <owner/repo> <alert-email> [monthly-budget-usd]"
REPO="${1:?$usage}"
EMAIL="${2:?$usage}"
BUDGET="${3:-20}"
TF_VERSION=1.17.3
HERE="$(cd "$(dirname "$0")" && pwd)"

step() { printf '\n==> %s\n' "$*"; }

REGION="${AWS_REGION:-$(aws configure get region 2>/dev/null || true)}"
export AWS_REGION="${REGION:-us-east-1}"
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
BUCKET="tfstate-${ACCOUNT}-${AWS_REGION}"
echo "Account $ACCOUNT, region $AWS_REGION, repository $REPO"

step "Terraform $TF_VERSION"
export PATH="$HOME/bin:$PATH"
if terraform version 2>/dev/null | head -1 | grep -qx "Terraform v$TF_VERSION"; then
  echo "Already installed."
else
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64) arch=arm64 ;;
    *) echo "Unsupported CPU: $(uname -m)" >&2; exit 1 ;;
  esac
  zip="terraform_${TF_VERSION}_linux_${arch}.zip"
  tmp=$(mktemp -d)
  curl -fsSLo "$tmp/$zip" "https://releases.hashicorp.com/terraform/$TF_VERSION/$zip"
  curl -fsSLo "$tmp/SHA256SUMS" \
    "https://releases.hashicorp.com/terraform/$TF_VERSION/terraform_${TF_VERSION}_SHA256SUMS"
  # Refuse a download that doesn't match HashiCorp's published checksum.
  (cd "$tmp" && grep " $zip\$" SHA256SUMS | sha256sum -c -)
  mkdir -p "$HOME/bin"
  python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extract("terraform", sys.argv[2])' \
    "$tmp/$zip" "$HOME/bin"
  chmod +x "$HOME/bin/terraform"
  rm -rf "$tmp"
  terraform version | head -1
fi

step "State bucket s3://$BUCKET"
if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Already exists."
elif [ "$AWS_REGION" = us-east-1 ]; then
  aws s3api create-bucket --bucket "$BUCKET" >/dev/null
else
  aws s3api create-bucket --bucket "$BUCKET" \
    --create-bucket-configuration "LocationConstraint=$AWS_REGION" >/dev/null
fi
aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$BUCKET" --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-encryption --bucket "$BUCKET" --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
echo "Versioned, encrypted and private."

step "GitHub login, roles, image registry, alerts and budget alarm"
cd "$HERE"
terraform init -input=false -reconfigure \
  -backend-config="bucket=$BUCKET" -backend-config="region=$AWS_REGION"

# An account can have only one GitHub OIDC provider. Reuse one that was
# created outside this setup.
create_oidc=true
if ! terraform state list 2>/dev/null | grep -q '^aws_iam_openid_connect_provider\.github'; then
  if aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[].Arn' \
    --output text | grep -q 'token.actions.githubusercontent.com'; then
    create_oidc=false
    echo "Reusing the GitHub OIDC provider that already exists in this account."
  fi
fi

terraform apply \
  -var "region=$AWS_REGION" \
  -var "github_repository=$REPO" \
  -var "alert_email=$EMAIL" \
  -var "monthly_budget_usd=$BUDGET" \
  -var "create_github_oidc_provider=$create_oidc"

step "Done. Add these as repository variables in GitHub"
echo "(Repository → Settings → Secrets and variables → Actions → Variables)"
echo
printf '  %-20s %s\n' \
  AWS_REGION "$AWS_REGION" \
  TF_STATE_BUCKET "$BUCKET" \
  AWS_PLAN_ROLE_ARN "$(terraform output -raw plan_role_arn)" \
  AWS_DEPLOY_ROLE_ARN "$(terraform output -raw deploy_role_arn)"
echo
echo "AWS has emailed $EMAIL: click the link in it to receive alarm emails."
echo "Then set AWS_ENABLED=true when you're ready to create the environments."
