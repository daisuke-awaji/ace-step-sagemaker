#!/usr/bin/env python3
"""
Test script for ACE-Step SageMaker endpoint.
"""
import os
import json
import base64
import boto3

ENDPOINT_NAME = os.environ.get("ENDPOINT_NAME", "ace-step-endpoint")
REGION = os.environ.get("AWS_REGION", "us-east-1")


def test_generation():
    """Test music generation."""
    print(f"Testing endpoint: {ENDPOINT_NAME}")
    
    runtime = boto3.client("sagemaker-runtime", region_name=REGION)
    
    # Test request
    request = {
        "prompt": "A cheerful acoustic guitar melody with soft drums",
        "lyrics": "[Instrumental]",
        "duration": 15,  # Short duration for quick test
        "inference_steps": 8,
        "seed": 42,
    }
    
    print(f"Request: {json.dumps(request, indent=2)}")
    print("Generating music...")
    
    response = runtime.invoke_endpoint(
        EndpointName=ENDPOINT_NAME,
        ContentType="application/json",
        Body=json.dumps(request),
    )
    
    result = json.loads(response["Body"].read().decode())
    
    if result.get("status") == "success":
        print(f"✅ Generation successful!")
        print(f"   Seed: {result.get('seed')}")
        
        # Save audio file
        audio_data = base64.b64decode(result["audio_base64"])
        output_file = "test_output.wav"
        with open(output_file, "wb") as f:
            f.write(audio_data)
        print(f"   Audio saved to: {output_file}")
        print(f"   File size: {len(audio_data) / 1024:.1f} KB")
    else:
        print(f"❌ Generation failed!")
        print(f"   Error: {result.get('error')}")
        if result.get("traceback"):
            print(f"   Traceback:\n{result.get('traceback')}")
    
    return result


if __name__ == "__main__":
    test_generation()
