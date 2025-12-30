# VoiceTask AI

VoiceTask AI is a cross-platform productivity tool that transforms voice notes into structured tasks using OpenAI Whisper and GPT-4o.

## Project Structure
- `backend/`: FastAPI application (Python)
- `frontend/`: Flutter application (Dart)
- `backend/serviceAccountKey.json`: Firebase Admin Credential (You must provide this)

## Prerequisites
- Python 3.9+
- Flutter SDK
- Firebase Project
- OpenAI API Key

## Installation

### 1. Firebase Setup
1. Create a project at [console.firebase.google.com](https://console.firebase.google.com).
2. Enable **Firestore Database** (start in Test Mode for development).
3. Go to **Project Settings > Service Accounts**.
4. Click **Generate new private key** and save the JSON file.
5. Rename it to `serviceAccountKey.json` and place it in the `backend/` folder.

### 2. Backend Setup
1. Navigate to the `backend` folder.
   ```bash
   cd backend
   ```
2. Create and activate a virtual environment.
   ```bash
   python -m venv venv
   source venv/bin/activate  # On Windows: venv\Scripts\activate
   ```
3. Install dependencies.
   ```bash
   pip install -r requirements.txt
   ```
4. Create a `.env` file in the `backend` directory:
   ```env
   SECRET_KEY=your_secret_key
   OPENAI_API_KEY=sk-...
   ```
5. Run the server.
   ```bash
   uvicorn main:app --reload
   ```
   The API will be available at `http://localhost:8000`.

### 3. Frontend Setup
1. Navigate to the `frontend` folder.
   ```bash
   cd frontend
   ```
2. Get dependencies.
   ```bash
   flutter pub get
   ```
3. Run the app.
   ```bash
   flutter run
   ```

## Usage
1. Log in with any email/password.
   - *First login with a new email will automatically create an account in Firestore.*
2. Record voice notes and see them transcribed and converted into tasks!
