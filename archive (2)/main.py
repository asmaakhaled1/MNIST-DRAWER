from fastapi import FastAPI
from pydantic import BaseModel
import numpy as np
import tensorflow as tf
from PIL import Image
import io
import base64
import joblib
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

model = tf.keras.models.load_model("model_full.keras")
artifacts = joblib.load("encoder.joblib")
encoder = artifacts["encoder"]

print(f"✅ Loaded {len(encoder.classes_)} classes")
print(f"   First 10: {list(encoder.classes_[:10])}")


class ImageInput(BaseModel):
    image: str


def preprocess(img: Image.Image):
    img = img.convert("L")
    img = img.resize((28, 28), Image.Resampling.LANCZOS)
    img_array = np.array(img, dtype=np.float32)
    
    
    img_array = img_array / 255.0
    
    if np.max(img_array) < 0.1:
        return None
    
    return img_array.reshape(1, 784)

def save_debug(img_original: Image.Image, x: np.ndarray):
    img_original.save("debug_input.png")
    Image.fromarray((x.reshape(28, 28) * 255).astype(np.uint8)).save("debug_processed.png")
    print("Saved debug_input.png + debug_processed.png")


@app.post("/predict_base64")
def predict(data: ImageInput):
    try:
        img_bytes = base64.b64decode(data.image)
        img = Image.open(io.BytesIO(img_bytes))

        x = preprocess(img)

        if x is None:
            return {"prediction": "?", "confidence": 0.0,
                    "message": "The image is empty"}

        pred = model.predict(x, verbose=0)
        idx = int(np.argmax(pred))
        confidence = float(np.max(pred))

       
        predicted_char = str(encoder.inverse_transform([idx])[0])

        top3_indices = np.argsort(pred[0])[-3:][::-1]
        top3 = [
            {
                "char": str(encoder.inverse_transform([int(i)])[0]),
                "confidence": round(float(pred[0][i]), 4)
            }
            for i in top3_indices
        ]

        return {
            "prediction": predicted_char,
            "confidence": round(confidence, 4),
            "index": idx,
            "top3": top3
        }

    except Exception as e:
        return {"error": str(e)}


@app.get("/classes")
def get_classes():
    return {
        "total": len(encoder.classes_),
        "classes": list(encoder.classes_)
    }