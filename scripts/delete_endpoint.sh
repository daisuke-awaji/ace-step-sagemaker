#!/bin/bash
set -e

REGION="${AWS_REGION:-us-east-1}"
ENDPOINT_NAME="${ENDPOINT_NAME:-ace-step-endpoint}"

echo "=== Delete SageMaker Endpoint ==="
echo "Endpoint: $ENDPOINT_NAME"

# Get endpoint config name
CONFIG_NAME=$(aws sagemaker describe-endpoint \
    --endpoint-name $ENDPOINT_NAME \
    --query 'EndpointConfigName' \
    --output text \
    --region $REGION 2>/dev/null) || true

# Get model name from config
if [ -n "$CONFIG_NAME" ]; then
    MODEL_NAME=$(aws sagemaker describe-endpoint-config \
        --endpoint-config-name $CONFIG_NAME \
        --query 'ProductionVariants[0].ModelName' \
        --output text \
        --region $REGION 2>/dev/null) || true
fi

# Delete endpoint
echo "Deleting endpoint..."
aws sagemaker delete-endpoint \
    --endpoint-name $ENDPOINT_NAME \
    --region $REGION 2>/dev/null || echo "Endpoint not found or already deleted"

# Delete endpoint config
if [ -n "$CONFIG_NAME" ]; then
    echo "Deleting endpoint config: $CONFIG_NAME"
    aws sagemaker delete-endpoint-config \
        --endpoint-config-name $CONFIG_NAME \
        --region $REGION 2>/dev/null || true
fi

# Delete model
if [ -n "$MODEL_NAME" ]; then
    echo "Deleting model: $MODEL_NAME"
    aws sagemaker delete-model \
        --model-name $MODEL_NAME \
        --region $REGION 2>/dev/null || true
fi

echo ""
echo "=== Done ==="
echo "Resources deleted. You may also want to delete:"
echo "  - S3 bucket with model artifacts"
echo "  - ECR repository with container image"
