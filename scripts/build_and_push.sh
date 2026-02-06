#!/bin/bash
set -e

# Configuration
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION="${AWS_REGION:-us-east-1}"
REPO_NAME="ace-step-inference"
IMAGE_TAG="latest"

echo "=== Build and Push ACE-Step Container ==="
echo "Account: $ACCOUNT_ID"
echo "Region: $REGION"
echo "Repository: $REPO_NAME"

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd $PROJECT_DIR

# Create ECR repository if not exists
aws ecr describe-repositories --repository-names $REPO_NAME --region $REGION 2>/dev/null || \
    aws ecr create-repository --repository-name $REPO_NAME --region $REGION

# Login to ECR
aws ecr get-login-password --region $REGION | \
    docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com

# Build image
echo "Building Docker image..."
docker build -t $REPO_NAME:$IMAGE_TAG .

# Tag and push
FULL_IMAGE_URI="$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/$REPO_NAME:$IMAGE_TAG"
echo "Pushing to $FULL_IMAGE_URI..."
docker tag $REPO_NAME:$IMAGE_TAG $FULL_IMAGE_URI
docker push $FULL_IMAGE_URI

echo ""
echo "=== Done ==="
echo "Image URI: $FULL_IMAGE_URI"
echo ""
echo "Set this environment variable for next steps:"
echo "export IMAGE_URI=$FULL_IMAGE_URI"
