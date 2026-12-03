import os
import re
import logging
import numpy as np

# Suppress TensorFlow info/warning logs before tf import
os.environ["TF_CPP_MIN_LOG_LEVEL"] = "2"          # 0=DEBUG 1=INFO 2=WARNING 3=ERROR
os.environ["TF_ENABLE_ONEDNN_OPTS"] = "0"          # silence oneDNN custom-ops notices

import tensorflow as tf
from PIL import Image, ImageOps
from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(title="PawCare AI Dog Breed Classification Backend")
logger = logging.getLogger(__name__)

# Enable CORS for Flutter Web clients
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Load classes
CLASSES_PATH = os.path.join(os.path.dirname(__file__), "classes.txt")
if not os.path.exists(CLASSES_PATH):
    CLASSES_PATH = "classes.txt"

if not os.path.exists(CLASSES_PATH):
    raise FileNotFoundError(f"Cannot find classes.txt in dog_model/ or project root.")

with open(CLASSES_PATH, "r") as f:
    class_names = [line.strip() for line in f if line.strip()]

# Clean class name for output
def format_breed_name(raw_name):
    # Remove nXXXXXXX- prefix
    clean = re.sub(r'^n\d+\-', '', raw_name)
    # Replace underscores and hyphens with spaces
    clean = clean.replace('_', ' ').replace('-', ' ')
    # Capitalize words
    return clean.title()

# Map raw name to formatted breed name
formatted_breeds = [format_breed_name(c) for c in class_names]

# Load model
MODEL_PATH = os.path.join(os.path.dirname(__file__), "dog_breed_detector.keras")
if not os.path.exists(MODEL_PATH):
    MODEL_PATH = "dog_breed_detector.keras"

print(f"Loading model from: {MODEL_PATH}")
try:
    model = tf.keras.models.load_model(MODEL_PATH, compile=False)
    if model.input_shape != (None, 224, 224, 3) or model.output_shape != (None, len(class_names)):
        raise ValueError("Model input or output does not match the scanner configuration.")
    print("Model loaded successfully.")
except Exception as e:
    print(f"Error loading model: {e}")
    model = None

def get_breed_attributes(breed_name: str) -> dict:
    breed_lower = breed_name.lower()
    
    attributes = {
        "size": "Medium",
        "energy": "Medium",
        "lifespan": "10-14 Years",
        "temperament": "Friendly, Active",
        "trainability": "Good",
        "shedding": "Moderate"
    }
    
    if "retriever" in breed_lower or "collie" in breed_lower or "shepherd" in breed_lower:
        attributes["size"] = "Large"
        attributes["energy"] = "High"
        attributes["lifespan"] = "10-13 Years"
        attributes["temperament"] = "Friendly, Intelligent, Loyal"
        attributes["trainability"] = "Excellent"
        attributes["shedding"] = "High"
    elif "chihuahua" in breed_lower or "toy" in breed_lower or "pomeranian" in breed_lower or "pug" in breed_lower or "maltese" in breed_lower or "shih tzu" in breed_lower or "pekingese" in breed_lower or "spaniel" in breed_lower:
        attributes["size"] = "Small"
        attributes["energy"] = "Medium"
        attributes["lifespan"] = "12-16 Years"
        attributes["temperament"] = "Affectionate, Lively, Devoted"
        attributes["trainability"] = "Good"
        attributes["shedding"] = "Low"
    elif "terrier" in breed_lower:
        attributes["size"] = "Small"
        attributes["energy"] = "High"
        attributes["lifespan"] = "11-15 Years"
        attributes["temperament"] = "Feisty, Alert, Courageous"
        attributes["trainability"] = "Good"
        attributes["shedding"] = "Moderate"
    elif "mastiff" in breed_lower or "dane" in breed_lower or "bernard" in breed_lower or "newfoundland" in breed_lower:
        attributes["size"] = "Giant"
        attributes["energy"] = "Low"
        attributes["lifespan"] = "8-10 Years"
        attributes["temperament"] = "Gentle, Protective, Calm"
        attributes["trainability"] = "Good"
        attributes["shedding"] = "High"
    elif "husky" in breed_lower or "malamute" in breed_lower or "samoyed" in breed_lower:
        attributes["size"] = "Large"
        attributes["energy"] = "High"
        attributes["lifespan"] = "12-14 Years"
        attributes["temperament"] = "Outgoing, Friendly, Dignified"
        attributes["trainability"] = "Fair"
        attributes["shedding"] = "High"
    elif "hound" in breed_lower or "beagle" in breed_lower or "basset" in breed_lower:
        attributes["size"] = "Medium"
        attributes["energy"] = "Medium"
        attributes["lifespan"] = "12-15 Years"
        attributes["temperament"] = "Gentle, Even-tempered, Curious"
        attributes["trainability"] = "Fair"
        attributes["shedding"] = "Moderate"
    elif "pointer" in breed_lower or "setter" in breed_lower or "vizsla" in breed_lower or "weimaraner" in breed_lower:
        attributes["size"] = "Large"
        attributes["energy"] = "High"
        attributes["lifespan"] = "10-14 Years"
        attributes["temperament"] = "Energetic, Trainable, Gentle"
        attributes["trainability"] = "Excellent"
        attributes["shedding"] = "Moderate"
    elif "poodle" in breed_lower:
        attributes["size"] = "Medium"
        attributes["energy"] = "High"
        attributes["lifespan"] = "12-15 Years"
        attributes["temperament"] = "Active, Proud, Intelligent"
        attributes["trainability"] = "Excellent"
        attributes["shedding"] = "Low"
    elif "bulldog" in breed_lower or "boxer" in breed_lower:
        attributes["size"] = "Medium"
        attributes["energy"] = "Medium"
        attributes["lifespan"] = "10-12 Years"
        attributes["temperament"] = "Playful, Friendly, Devoted"
        attributes["trainability"] = "Good"
        attributes["shedding"] = "Low"
        
    return attributes

@app.get("/")
def read_root():
    if model is None:
        raise HTTPException(status_code=503, detail="The breed model is unavailable.")
    return {"status": "ok", "message": "PawCare AI Breed Classification API is running."}

@app.post("/predict")
def predict(file: UploadFile = File(...)):
    if model is None:
        raise HTTPException(status_code=503, detail="The breed model is unavailable.")

    try:
        with Image.open(file.file) as image:
            image = ImageOps.exif_transpose(image).convert("RGB").resize((224, 224))
            pixels = np.asarray(image)[None, ...]
    except (OSError, ValueError, Image.DecompressionBombError) as error:
        raise HTTPException(status_code=400, detail="Choose a valid dog photo.") from error

    try:
        # EfficientNet handles rescaling inside the saved model.
        scores = model(pixels, training=False).numpy()[0]
        if not np.isfinite(scores).all():
            raise ValueError("Model returned a non-finite score.")
    except Exception as error:
        logger.exception("Breed prediction failed")
        raise HTTPException(status_code=500, detail="The scan failed. Please try again.") from error

    matches = [
        {"breed": formatted_breeds[index], "confidence": round(float(scores[index]) * 100, 1)}
        for index in np.argsort(scores)[::-1][:3]
    ]
    return {
        **matches[0],
        "attributes": get_breed_attributes(matches[0]["breed"]),
        "matches": matches,
    }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app:app", host="0.0.0.0", port=8000, reload=True)
