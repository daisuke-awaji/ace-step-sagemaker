"""
SageMaker Inference Script for ACE-Step 1.5 (Minimal Version)
DiT-only mode for faster startup and lower memory usage.
"""
import os
import sys
import json
import base64
import tempfile
import traceback
from typing import Any, Optional

# Add ACE-Step to path
sys.path.insert(0, "/opt/program/ace-step")

import torch
import soundfile as sf

# Global handler
_handler = None
_initialized = False


def _get_handler():
    """Lazy initialization of handler."""
    global _handler, _initialized
    
    if _initialized:
        return _handler
    
    from acestep.handler import AceStepHandler
    
    model_dir = os.environ.get("SM_MODEL_DIR", "/opt/ml/model")
    device = "cuda" if torch.cuda.is_available() else "cpu"
    
    print(f"Initializing ACE-Step handler...")
    print(f"Model dir: {model_dir}")
    print(f"Device: {device}")
    print(f"CUDA available: {torch.cuda.is_available()}")
    
    if torch.cuda.is_available():
        print(f"GPU: {torch.cuda.get_device_name(0)}")
        print(f"VRAM: {torch.cuda.get_device_properties(0).total_memory / 1024**3:.1f} GB")
    
    _handler = AceStepHandler()
    
    # Find model paths
    dit_path = os.path.join(model_dir, "acestep-v15-turbo")
    if not os.path.exists(dit_path):
        # Try alternative path structure
        for name in os.listdir(model_dir):
            if "turbo" in name.lower():
                dit_path = os.path.join(model_dir, name)
                break
    
    print(f"DiT model path: {dit_path}")
    
    # Initialize without LM for minimal memory usage
    _handler.initialize_service(
        config_path=dit_path,
        device=device,
        dtype=torch.float16,
        init_lm=False,  # DiT-only mode
    )
    
    _initialized = True
    print("Handler initialized successfully!")
    return _handler


def model_fn(model_dir: str):
    """Load model - called once at startup."""
    print(f"model_fn called with model_dir: {model_dir}")
    os.environ["SM_MODEL_DIR"] = model_dir
    return _get_handler()


def input_fn(request_body: str, content_type: str = "application/json"):
    """Parse input request."""
    if content_type == "application/json":
        return json.loads(request_body)
    raise ValueError(f"Unsupported content type: {content_type}")


def predict_fn(input_data: dict, model) -> dict:
    """Generate music from input."""
    try:
        handler = model if model else _get_handler()
        
        # Extract parameters with defaults
        prompt = input_data.get("prompt", "A beautiful melody")
        lyrics = input_data.get("lyrics", "[Instrumental]")
        duration = input_data.get("duration", 30)
        inference_steps = input_data.get("inference_steps", 8)
        seed = input_data.get("seed", -1)
        batch_size = input_data.get("batch_size", 1)
        
        print(f"Generating music: prompt='{prompt[:50]}...', duration={duration}s")
        
        # Prepare seed
        if seed == -1:
            import random
            seed = random.randint(0, 2**31 - 1)
        
        # Generate using handler directly
        with tempfile.TemporaryDirectory() as tmpdir:
            result = handler.generate(
                caption=prompt,
                lyrics=lyrics,
                bpm=None,
                key_scale="",
                time_signature="",
                vocal_language="en",
                audio_duration=duration,
                inference_steps=inference_steps,
                guidance_scale=7.0,
                seed_input=str(seed),
                use_random_seed=(seed == -1),
                audio_code_string="",
                task_type="text2music",
                batch_size=batch_size,
                reference_audio_path=None,
                src_audio_path=None,
                repainting_start=0,
                repainting_end=-1,
                instruction="",
                audio_cover_strength=1.0,
                use_adg=False,
                cfg_interval_start=0.0,
                cfg_interval_end=1.0,
                use_erg=False,
                erg_chunk_seconds=0,
                erg_overlap_seconds=0,
            )
            
            # result is tuple: (audio1_path, audio2_path, info, seed_str)
            audio_path = result[0] if result[0] else result[1]
            
            if audio_path and os.path.exists(audio_path):
                with open(audio_path, "rb") as f:
                    audio_bytes = f.read()
                audio_base64 = base64.b64encode(audio_bytes).decode("utf-8")
                
                return {
                    "status": "success",
                    "audio_base64": audio_base64,
                    "format": "wav",
                    "sample_rate": 48000,
                    "seed": seed,
                    "info": result[2] if len(result) > 2 else "",
                }
            else:
                return {
                    "status": "error",
                    "error": "No audio file generated",
                }
                
    except Exception as e:
        traceback.print_exc()
        return {
            "status": "error",
            "error": str(e),
            "traceback": traceback.format_exc(),
        }


def output_fn(prediction: dict, accept: str = "application/json") -> str:
    """Serialize output."""
    return json.dumps(prediction)


# SageMaker Inference Toolkit entrypoint
if __name__ == "__main__":
    from sagemaker_inference import model_server
    model_server.start_model_server(handler_service="inference:handle")
