#!/bin/bash
set -e

# Configuration
BUCKET_NAME="${BUCKET_NAME:-ace-step-models-$(aws sts get-caller-identity --query Account --output text)}"
REGION="${AWS_REGION:-us-east-1}"

echo "=== ACE-Step Model Download and Upload ==="
echo "Bucket: $BUCKET_NAME"
echo "Region: $REGION"

# Create S3 bucket if not exists
aws s3 mb s3://$BUCKET_NAME --region $REGION 2>/dev/null || true

# Create temp directory
WORK_DIR=$(mktemp -d)
echo "Working directory: $WORK_DIR"

# Install huggingface_hub if needed
pip install -q huggingface_hub

# Download model from HuggingFace
echo "Downloading ACE-Step model from HuggingFace..."
cd $WORK_DIR

python3 << 'EOF'
from huggingface_hub import snapshot_download
import os

# Download main model (turbo + vae + embeddings)
print("Downloading ACE-Step/Ace-Step1.5...")
snapshot_download(
    repo_id="ACE-Step/Ace-Step1.5",
    local_dir="./model",
    local_dir_use_symlinks=False,
)
print("Download complete!")
EOF

# Create model.tar.gz
echo "Creating model.tar.gz..."
cd $WORK_DIR/model
tar -czvf ../model.tar.gz .

# Upload to S3
echo "Uploading to S3..."
aws s3 cp $WORK_DIR/model.tar.gz s3://$BUCKET_NAME/ace-step/model.tar.gz

# Cleanup
rm -rf $WORK_DIR

echo ""
echo "=== Done ==="
echo "Model uploaded to: s3://$BUCKET_NAME/ace-step/model.tar.gz"
echo ""
echo "Set this environment variable for next steps:"
echo "export MODEL_S3_URI=s3://$BUCKET_NAME/ace-step/model.tar.gz"
