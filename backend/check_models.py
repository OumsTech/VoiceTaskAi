import os
import google.generativeai as genai
from dotenv import load_dotenv

load_dotenv()
API_KEY = os.getenv("GEMINI_API_KEY")
print(f"Checking key: {API_KEY[:5]}...")

try:
    genai.configure(api_key=API_KEY)
    print("Available Models:")
    found = False
    for m in genai.list_models():
        if 'generateContent' in m.supported_generation_methods:
            print(f" - {m.name}")
            found = True
    if not found:
        print("No models found supporting generateContent.")
except Exception as e:
    print(f"Error: {e}")
