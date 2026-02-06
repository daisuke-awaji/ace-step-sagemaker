#!/bin/bash
set -e

# Configuration
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION="${AWS_REGION:-us-east-1}"
ENDPOINT_NAME="${ENDPOINT_NAME:-ace-step-endpoint}"
INSTANCE_TYPE="${INSTANCE_TYPE:-ml.g5.xlarge}"

# Required environment variables
MODEL_S3_URI="${MODEL_S3_URI:-s3://ace-step-models-$ACCOUNT_ID/ace-step/model.tar.gz}"
IMAGE_URI="${IMAGE_URI:-$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/ace-step-inference:latest}"

echo "=== Create SageMaker Endpoint ==="
echo "Endpoint: $ENDPOINT_NAME"
echo "Instance: $INSTANCE_TYPE"
echo "Model: $MODEL_S3_URI"
echo "Image: $IMAGE_URI"

# Create IAM role if not exists
ROLE_NAME="AceStepSageMakerRole"
ROLE_ARN="arn:aws:iam::$ACCOUNT_ID:role/$ROLE_NAME"

if ! aws iam get-role --role-name $ROLE_NAME 2>/dev/null; then
    echo "Creating IAM role..."
    
    cat > /tmp/trust-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "sagemaker.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

    aws iam create-role \
        --role-name $ROLE_NAME \
        --assume-role-policy-document file:///tmp/trust-policy.json
    
    aws iam attach-role-policy \
        --role-name $ROLE_NAME \
        --policy-arn arn:aws:iam::aws:policy/AmazonSageMakerFullAccess
    
    aws iam attach-role-policy \
        --role-name $ROLE_NAME \
        --policy-arn arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess
    
    echo "Waiting for role propagation..."
    sleep 10
fi

# Create Model
MODEL_NAME="ace-step-model-$(date +%Y%m%d%H%M%S)"
echo "Creating model: $MODEL_NAME"

aws sagemaker create-model \
    --model-name $MODEL_NAME \
    --primary-container \
        Image=$IMAGE_URI,ModelDataUrl=$MODEL_S3_URI \
    --execution-role-arn $ROLE_ARN \
    --region $REGION

# Create Endpoint Config
CONFIG_NAME="ace-step-config-$(date +%Y%m%d%H%M%S)"
echo "Creating endpoint config: $CONFIG_NAME"

aws sagemaker create-endpoint-config \
    --endpoint-config-name $CONFIG_NAME \
    --production-variants \
        VariantName=primary,ModelName=$MODEL_NAME,InitialInstanceCount=1,InstanceType=$INSTANCE_TYPE \
    --region $REGION

# Create Endpoint
echo "Creating endpoint: $ENDPOINT_NAME (this may take 5-10 minutes)..."

# Delete existing endpoint if exists
aws sagemaker delete-endpoint --endpoint-name $ENDPOINT_NAME --region $REGION 2>/dev/null || true
sleep 5

aws sagemaker create-endpoint \
    --endpoint-name $ENDPOINT_NAME \
    --endpoint-config-name $CONFIG_NAME \
    --region $REGION

# Wait for endpoint
echo "Waiting for endpoint to be InService..."
aws sagemaker wait endpoint-in-service --endpoint-name $ENDPOINT_NAME --region $REGION

echo ""
echo "=== Done ==="
echo "Endpoint is ready: $ENDPOINT_NAME"
echo ""
echo "Test with:"
echo "  python scripts/test_endpoint.py"
