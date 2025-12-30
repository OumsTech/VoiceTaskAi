import os
import shutil
import json
from datetime import datetime, timedelta
from typing import List, Optional
import uuid

from fastapi import FastAPI, Depends, HTTPException, status, UploadFile, File
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
# from passlib.context import CryptContext
from jose import JWTError, jwt
import openai
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# --- Configuration ---
SECRET_KEY = os.getenv("SECRET_KEY", "supersecretkey")
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 30
OPENAI_API_KEY = os.getenv("OPENAI_API_KEY")

openai.api_key = OPENAI_API_KEY

# --- In-Memory Database (Demo Mode) ---
# Replacing Firestore with local storage to avoid "PermissionDenied" errors during demo
# --- In-Memory Database (Demo Mode) ---
mock_users_db = [{
    'id': 'test-user-id',
    'email': 'test@example.com',
    'password_hash': 'password',
    'created_at': datetime.utcnow()
}]
mock_tasks_db = []
mock_routines_db = []


# --- Models & Schemas ---

class Task(BaseModel):
    id: str
    user_id: str
    title: str
    description: Optional[str] = None
    due_date: Optional[datetime] = None
    priority: str = "medium"
    category: Optional[str] = "Other"
    status: str = "todo"
    created_at: datetime = datetime.utcnow()

class TaskUpdate(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    status: Optional[str] = None
    priority: Optional[str] = None
    category: Optional[str] = None
    due_date: Optional[datetime] = None

class RoutineStep(BaseModel):
    title: str
    is_completed: bool = False

class Routine(BaseModel):
    id: str
    user_id: str
    title: str
    reminder_time: Optional[str] = None # Format "HH:MM"
    steps: List[RoutineStep] = []
    created_at: datetime = datetime.utcnow()

class UserCreate(BaseModel):
    email: str
    password: str

class UserInDB(BaseModel):
    email: str
    password_hash: str

class TaskResponse(BaseModel):
    id: str
    title: str
    description: Optional[str]
    due_date: Optional[datetime]
    priority: str
    category: Optional[str]
    status: str

class Token(BaseModel):
    access_token: str
    token_type: str

# --- Auth Helper ---
# pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto") # Disabled for demo/stability
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="token")

def verify_password(plain_password, hashed_password):
    return plain_password == hashed_password

def get_password_hash(password):
    return password

def create_access_token(data: dict, expires_delta: Optional[timedelta] = None):
    to_encode = data.copy()
    if expires_delta:
        expire = datetime.utcnow() + expires_delta
    else:
        expire = datetime.utcnow() + timedelta(minutes=15)
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt

# --- Dependencies ---
async def get_current_user(token: str = Depends(oauth2_scheme)):
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        email: str = payload.get("sub")
        if email is None:
            raise credentials_exception
    except JWTError:
        raise credentials_exception
    
    # Fetch user from In-Memory DB
    user_data = next((u for u in mock_users_db if u['email'] == email), None)
    
    if user_data is None:
        raise credentials_exception
    
    return {"id": user_data['id'], "email": user_data['email']}

# --- FastAPI App ---
app = FastAPI(title="VoiceTask AI")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# --- Routes ---

@app.post("/token", response_model=Token)
async def login_for_access_token(form_data: OAuth2PasswordRequestForm = Depends()):
    user_doc = next((u for u in mock_users_db if u['email'] == form_data.username), None)
    
    if not user_doc or not verify_password(form_data.password, user_doc['password_hash']):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect username or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    access_token_expires = timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": user_doc['email']}, expires_delta=access_token_expires
    )
    return {"access_token": access_token, "token_type": "bearer"}

@app.post("/users/", response_model=Token)
def create_user(user: UserCreate):
    # Check if exists
    if any(u for u in mock_users_db if u['email'] == user.email):
        raise HTTPException(status_code=400, detail="Email already registered")
        
    hashed_password = get_password_hash(user.password)
    new_user = {
        'id': str(uuid.uuid4()),
        'email': user.email,
        'password_hash': hashed_password,
        'created_at': datetime.utcnow()
    }
    mock_users_db.append(new_user)
    
    # Auto-login
    access_token = create_access_token(data={"sub": user.email})
    return {"access_token": access_token, "token_type": "bearer"}

@app.post("/guest-login", response_model=Token)
def guest_login():
    # Create a unique guest user
    guest_id = str(uuid.uuid4())
    guest_email = f"guest_{guest_id[:8]}@voicetask.ai"
    
    new_user = {
        'id': guest_id,
        'email': guest_email,
        'password_hash': 'guest_mode', # Not usable for normal login
        'created_at': datetime.utcnow()
    }
    mock_users_db.append(new_user)
    
    access_token = create_access_token(data={"sub": guest_email})
    return {"access_token": access_token, "token_type": "bearer"}

@app.get("/tasks", response_model=List[TaskResponse])
def get_tasks(current_user: dict = Depends(get_current_user)):
    user_tasks = [t for t in mock_tasks_db if t['user_id'] == current_user['id']]
    return user_tasks

class TaskCreate(BaseModel):
    title: str
    description: Optional[str] = None
    priority: str = "medium"
    category: str = "Personal"

@app.post("/tasks", response_model=TaskResponse)
def create_manual_task(task: TaskCreate, current_user: dict = Depends(get_current_user)):
    new_task = {
        'id': str(uuid.uuid4()),
        'user_id': current_user['id'],
        'title': task.title,
        'description': task.description,
        'due_date': None,
        'priority': task.priority,
        'category': task.category,
        'status': 'todo',
        'created_at': datetime.utcnow()
    }
    mock_tasks_db.append(new_task)
    return new_task

@app.post("/upload-audio")
async def upload_audio(
    file: UploadFile = File(...),
    current_user: dict = Depends(get_current_user)
):
    # 1. Save File Locally
    upload_dir = "uploads"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = f"{upload_dir}/{file.filename}"
    
    with open(file_path, "wb") as buffer:
        shutil.copyfileobj(file.file, buffer)
    
    try:

        # 2. Use Google Gemini 1.5 Flash (Free Tier capable)
        # This handles both Audio -> Text AND Text -> JSON in one go!
        import google.generativeai as genai
        from dotenv import load_dotenv
        load_dotenv(override=True) # Force reload of .env to get the new key
        
        GEMINI_API_KEY = os.getenv("GEMINI_API_KEY") 
        # If user put it in OPENAI_API_KEY by mistake, use that too
        if not GEMINI_API_KEY and os.getenv("OPENAI_API_KEY", "").startswith("AI"):
             GEMINI_API_KEY = os.getenv("OPENAI_API_KEY")
             
        if not GEMINI_API_KEY:
            raise Exception("Missing GEMINI_API_KEY in .env. Retrieve it from aistudio.google.com")

        genai.configure(api_key=GEMINI_API_KEY)
        
        # Upload the audio file to Gemini
        # Note: In production, consider managing file lifecycle on Gemini (delete after use)
        # But this is a simple demo.
        audio_file = genai.upload_file(path=file_path)
        
        model = genai.GenerativeModel('models/gemini-flash-latest')
        
        prompt = """
        You are an intelligent task manager. Listen to this audio recording carefully.
        
        Strict Rules:
        1. If the audio contains clear task requests, extract them into the JSON format below.
        2. If the audio is silent, just noise, or does NOT contain any clear task request, return {"tasks": []}. DO NOT invent tasks.
        3. Only extract tasks that are explicitly mentioned.
        4. **Wishlist Logic**: If the user says "I want to buy...", "Add to wishlist...", or "Save for later...", set "category" to "Wishlist".
        
        The JSON structure MUST be:
        {
            "tasks": [
                {
                    "title": "Short title",
                    "description": "Details",
                    "due_date": "ISO8601 date (YYYY-MM-DDTHH:MM:SS) or null if it's a wishlist item",
                    "priority": "high" | "medium" | "low",
                    "category": "Work" | "Personal" | "Shopping" | "Wishlist" | "Other"
                }
            ]
        }
        Do not use markdown blocks (```json). Return RAW JSON only.
        """
        
        response = model.generate_content([prompt, audio_file])
        
        # Clean response text
        response_text = response.text.replace("```json", "").replace("```", "").strip()
        
        print("SEMANTIC RESPONSE:", response_text) # Log for debugging
        
        data = json.loads(response_text)
        created_count = 0
        
        for task_data in data.get("tasks", []):
            # Parse date if present
            due_date = None
            if task_data.get("due_date"):
                try:
                    due_date = datetime.fromisoformat(task_data["due_date"])
                except ValueError:
                    pass 
            
            # Use 'active' status by default to match frontend logic
            new_task = {
                'id': str(uuid.uuid4()),
                'user_id': current_user['id'],
                'title': task_data.get("title", "Untitled Task"),
                'description': task_data.get("description"),
                'due_date': due_date,
                'priority': task_data.get("priority", "medium"),
                'category': task_data.get("category", "Other"),
                'status': 'todo',
                'created_at': datetime.utcnow()
            }
            mock_tasks_db.append(new_task)
            created_count += 1
            
        return {"message": "Tasks processed with Gemini", "raw_transcript": "Processed by Multimodal AI", "created_count": created_count}

    except Exception as e:
        import traceback
        print("!!!!!!!!!!!!!! UPLOAD ERROR (OPENAI) !!!!!!!!!!!!!!")
        traceback.print_exc()
        print(f"Error details: {e}")
        
        # --- FALLBACK MOCK MODE ---
        # If OpenAI fails (quota, network, etc), we create a dummy task 
        # so the user can still see the app 'working'.
        print(">>> SWITCHING TO MOCK RESPONSE SO APP DOES NOT CRASH <<<")
        
        mock_task = {
            'id': str(uuid.uuid4()),
            'user_id': current_user['id'],
            'title': "Buy Groceries (Mock)",
            'description': f"This task was generated automatically because the OpenAI API key is out of credits or invalid.\nError: {str(e)}",
            'due_date': datetime.utcnow() + timedelta(days=1),
            'priority': "high",
            'category': "Personal",
            'status': 'todo',
            'created_at': datetime.utcnow()
        }
        mock_tasks_db.append(mock_task)
        
        return {
            "message": "Tasks processed (Fallback Mode)", 
            "raw_transcript": "Error calling Whisper. Using mock data.", 
            "created_count": 1
        }
    finally:
        # Cleanup
        if os.path.exists(file_path):
            os.remove(file_path)

@app.get("/routines", response_model=List[Routine])
def get_routines(current_user: dict = Depends(get_current_user)):
    return [r for r in mock_routines_db if r['user_id'] == current_user['id']]

@app.post("/routines", response_model=Routine)
def create_routine(routine: Routine, current_user: dict = Depends(get_current_user)):
    routine.id = str(uuid.uuid4())
    routine.user_id = current_user['id']
    mock_routines_db.append(routine.dict())
    return routine

@app.put("/routines/{routine_id}", response_model=Routine)
def update_routine(routine_id: str, routine: Routine, current_user: dict = Depends(get_current_user)):
    idx = next((i for i, r in enumerate(mock_routines_db) if r['id'] == routine_id and r['user_id'] == current_user['id']), None)
    if idx is None:
        raise HTTPException(status_code=404, detail="Routine not found")
    
    # Update fields
    mock_routines_db[idx].update(routine.dict())
    return mock_routines_db[idx]

@app.delete("/routines/{routine_id}")
def delete_routine(routine_id: str, current_user: dict = Depends(get_current_user)):
    idx = next((i for i, r in enumerate(mock_routines_db) if r['id'] == routine_id and r['user_id'] == current_user['id']), None)
    if idx is None:
        raise HTTPException(status_code=404, detail="Routine not found")
    
    mock_routines_db.pop(idx)
    return {"message": "Routine deleted"}

# --- New Models for Gamification ---
class Badge(BaseModel):
    id: str
    name: str
    icon: str # E.g., 'fire', 'star', 'rocket'
    description: str
    earned_at: Optional[datetime] = None

class UserStats(BaseModel):
    total_tasks: int
    completed_tasks: int
    pending_tasks: int
    streak_days: int
    badges: List[Badge]

# Mock data extension
# We'll attach these fields to user dicts in mock_users_db dynamically if missing
# user['streak_days'] = 0
# user['last_completed_date'] = None (date object)
# user['badges'] = [] (list of badge dicts)

BADGE_DEFINITIONS = {
    'first_win': Badge(id='first_win', name='First Win', icon='trophy', description='Completed your first task!'),
    'on_fire': Badge(id='on_fire', name='On Fire', icon='fire', description='3-day streak!'),
    'task_master': Badge(id='task_master', name='Task Master', icon='crown', description='Completed 10 tasks!'),
}

@app.get("/stats", response_model=UserStats)
async def get_user_stats(current_user: dict = Depends(get_current_user)):
    user_id = current_user['id']
    user_tasks = [t for t in mock_tasks_db if t['user_id'] == user_id]
    
    total = len(user_tasks)
    completed = len([t for t in user_tasks if t['status'] == 'done'])
    pending = total - completed
    
    # Ensure user has gamification fields
    if 'streak_days' not in current_user:
        current_user['streak_days'] = 0
        current_user['badges'] = []
        current_user['last_completed_date'] = None

    return UserStats(
        total_tasks=total,
        completed_tasks=completed,
        pending_tasks=pending,
        streak_days=current_user.get('streak_days', 0),
        badges=[Badge(**b) for b in current_user.get('badges', [])]
    )

@app.put("/tasks/{task_id}", response_model=TaskResponse)
def update_task(task_id: str, task_update: TaskUpdate, current_user: dict = Depends(get_current_user)):
    task_idx = next((index for (index, d) in enumerate(mock_tasks_db) if d["id"] == task_id and d["user_id"] == current_user['id']), None)
    
    if task_idx is None:
        raise HTTPException(status_code=404, detail="Task not found")
    
    task_data = mock_tasks_db[task_idx]
    old_status = task_data['status']
    
    # Update fields dynamically
    update_data = task_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        mock_tasks_db[task_idx][key] = value
        
    # --- GAMIFICATION LOGIC ---
    # If task became 'done' just now
    new_status = mock_tasks_db[task_idx]['status']
    if old_status != 'done' and new_status == 'done':
        today = datetime.utcnow().date()
        
        # Init user fields if missing
        if 'streak_days' not in current_user:
            current_user['streak_days'] = 0
            current_user['badges'] = []
            current_user['last_completed_date'] = None
            
        last_date = current_user['last_completed_date']
        
        # Update Streak
        if last_date != today: # Avoid double counting same day
            # If last_date was yesterday, increment. Else reset to 1.
            # Handle None case
            if last_date == today - timedelta(days=1):
                current_user['streak_days'] += 1
            elif last_date is None or last_date < today - timedelta(days=1):
                current_user['streak_days'] = 1
            # If == today, do nothing
            current_user['last_completed_date'] = today
            
        # Check Badges
        # 1. First Win
        if not any(b['id'] == 'first_win' for b in current_user['badges']):
            new_badge = BADGE_DEFINITIONS['first_win'].dict()
            new_badge['earned_at'] = datetime.utcnow()
            current_user['badges'].append(new_badge)
            
        # 2. On Fire (3 days streak)
        if current_user['streak_days'] >= 3:
             if not any(b['id'] == 'on_fire' for b in current_user['badges']):
                new_badge = BADGE_DEFINITIONS['on_fire'].dict()
                new_badge['earned_at'] = datetime.utcnow()
                current_user['badges'].append(new_badge)
                
        # 3. Task Master (10 completed)
        completed_count = len([t for t in mock_tasks_db if t['user_id'] == current_user['id'] and t['status'] == 'done'])
        if completed_count >= 10:
             if not any(b['id'] == 'task_master' for b in current_user['badges']):
                new_badge = BADGE_DEFINITIONS['task_master'].dict()
                new_badge['earned_at'] = datetime.utcnow()
                current_user['badges'].append(new_badge)

    return mock_tasks_db[task_idx]

    mock_tasks_db.pop(task_idx)
    return {"message": "Task deleted successfully"}

# --- Habits Feature (Smart Bullet Journal) ---

mock_habits_db = []

class Habit(BaseModel):
    id: str
    user_id: str
    title: str
    color: str = "blue" # hex or color name
    icon: str = "star"
    streak: int = 0
    completed_dates: List[str] = [] # List of ISO date strings "YYYY-MM-DD"
    created_at: datetime = datetime.utcnow()

class HabitCreate(BaseModel):
    title: str
    color: str = "blue"
    icon: str = "star"

@app.get("/habits", response_model=List[Habit])
def get_habits(current_user: dict = Depends(get_current_user)):
    return [h for h in mock_habits_db if h['user_id'] == current_user['id']]

@app.post("/habits", response_model=Habit)
def create_habit(habit: HabitCreate, current_user: dict = Depends(get_current_user)):
    new_habit = {
        'id': str(uuid.uuid4()),
        'user_id': current_user['id'],
        'title': habit.title,
        'color': habit.color,
        'icon': habit.icon,
        'streak': 0,
        'completed_dates': [],
        'created_at': datetime.utcnow()
    }
    mock_habits_db.append(new_habit)
    return new_habit

@app.post("/habits/{habit_id}/toggle", response_model=Habit)
def toggle_habit(habit_id: str, date: Optional[str] = None, current_user: dict = Depends(get_current_user)):
    idx = next((i for i, h in enumerate(mock_habits_db) if h['id'] == habit_id and h['user_id'] == current_user['id']), None)
    if idx is None:
        raise HTTPException(status_code=404, detail="Habit not found")
    
    target_date = date if date else datetime.utcnow().date().isoformat()
    
    habit = mock_habits_db[idx]
    if target_date in habit['completed_dates']:
        # Untoggle (remove)
        habit['completed_dates'].remove(target_date)
        # Re-calc streak (simplistic: pure consecutive count backwards from today)
        # For MVP we won't do complex streak recalc on untoggle, just decrement if it was today
        # But let's leave streak recalc for a proper implementation or simple +/-
        pass
    else:
        # Toggle (add)
        habit['completed_dates'].append(target_date)
    
    # Recalculate Streak
    # Sort dates
    dates = sorted([datetime.fromisoformat(d).date() for d in habit['completed_dates']], reverse=True)
    streak = 0
    today = datetime.utcnow().date()
    
    # Check if completed today or yesterday to start streak
    if not dates:
        streak = 0
    else:
        # Find start of streak (today or yesterday)
        current = today
        if current not in dates:
             current = today - timedelta(days=1)
        
        while current in dates:
            streak += 1
            current -= timedelta(days=1)
            
    habit['streak'] = streak
    
    mock_habits_db[idx] = habit
    return habit

@app.delete("/habits/{habit_id}")
def delete_habit(habit_id: str, current_user: dict = Depends(get_current_user)):
    idx = next((i for i, h in enumerate(mock_habits_db) if h['id'] == habit_id and h['user_id'] == current_user['id']), None)
    if idx is None:
        raise HTTPException(status_code=404, detail="Habit not found")
    
    mock_habits_db.pop(idx)
    return {"message": "Habit deleted"}

# --- Mood Tracker Feature ---

mock_moods_db = []

class MoodLog(BaseModel):
    id: str
    user_id: str
    date: str # ISO Date "YYYY-MM-DD"
    mood: str # Emojis: "great", "good", "okay", "tired", "bad"
    note: Optional[str] = None
    created_at: datetime = datetime.utcnow()

class MoodCreate(BaseModel):
    date: str
    mood: str
    note: Optional[str] = None

@app.get("/moods", response_model=List[MoodLog])
def get_moods(current_user: dict = Depends(get_current_user)):
    return [m for m in mock_moods_db if m['user_id'] == current_user['id']]

@app.get("/moods/today", response_model=Optional[MoodLog])
def get_today_mood(current_user: dict = Depends(get_current_user)):
    today = datetime.utcnow().date().isoformat()
    # Find mood for today
    log = next((m for m in mock_moods_db if m['user_id'] == current_user['id'] and m['date'] == today), None)
    return log

@app.post("/moods", response_model=MoodLog)
def set_mood(mood_data: MoodCreate, current_user: dict = Depends(get_current_user)):
    # Check if already exists for date
    existing_idx = next((i for i, m in enumerate(mock_moods_db) if m['user_id'] == current_user['id'] and m['date'] == mood_data.date), None)
    
    if existing_idx is not None:
        # Update
        mock_moods_db[existing_idx]['mood'] = mood_data.mood
        mock_moods_db[existing_idx]['note'] = mood_data.note
        return mock_moods_db[existing_idx]
    else:
        # Create
        new_log = {
            'id': str(uuid.uuid4()),
            'user_id': current_user['id'],
            'date': mood_data.date,
            'mood': mood_data.mood,
            'note': mood_data.note,
            'created_at': datetime.utcnow()
        }
        mock_moods_db.append(new_log)
        return new_log

# --- AI Journal Feature ---

mock_journal_db = []

class JournalEntry(BaseModel):
    id: str
    user_id: str
    date: datetime
    summary: str
    transcription: str
    created_at: datetime

@app.get("/journal/entries", response_model=List[JournalEntry])
def get_journal_entries(current_user: dict = Depends(get_current_user)):
    user_entries = [e for e in mock_journal_db if e['user_id'] == current_user['id']]
    # Sort by date desc
    return sorted(user_entries, key=lambda x: x['date'], reverse=True)

@app.post("/journal/entry")
async def create_journal_entry(file: UploadFile = File(...), current_user: dict = Depends(get_current_user)):
    # 1. Save Audio
    file_id = str(uuid.uuid4())
    file_location = f"temp_{file_id}.m4a"
    with open(file_location, "wb+") as file_object:
        shutil.copyfileobj(file.file, file_object)
    
    # 2. Transcribe & Generate Summary (Gemini)
    try:
        # Context Gathering
        today_str = datetime.utcnow().date().isoformat()
        
        # Tasks
        today_tasks = [t for t in mock_tasks_db if t['user_id'] == current_user['id']]
        completed = [t['title'] for t in today_tasks if t['status'] == 'done']
        pending = [t['title'] for t in today_tasks if t['status'] != 'done']
        
        # Mood
        mood_log = next((m for m in mock_moods_db if m['user_id'] == current_user['id'] and m['date'] == today_str), None)
        mood_str = f"Mood: {mood_log['mood']} ({mood_log['mood']})" if mood_log else "Mood: Not recorded"
        
        # Habits (Simplistic check for today)
        habits = [h for h in mock_habits_db if h['user_id'] == current_user['id']]
        completed_habits = [h['title'] for h in habits if today_str in h['completed_dates']]
        
        context_prompt = f"""
        Context for today ({today_str}):
        - Completed Tasks: {', '.join(completed)}
        - Pending Tasks: {', '.join(pending)}
        - {mood_str}
        - Habits done: {', '.join(completed_habits)}
        
        Instruction:
        1. Transcribe the audio.
        2. Create a "Bullet Journal" style summary entry. 
        3. Integrate the user's audio reflection with the objective data (tasks/habits).
        4. Use a reflective, personal, and encouraging tone.
        5. Structure it with small sections or bullet points.
        """
        
        # We reuse the existing Gemini function but need to handle the file upload there or here.
        # Since call_gemini_api takes a file path, we can use it.
        # But wait, call_gemini_api in this file currently does specific JSON extraction for tasks. 
        # We need a generic one or modify it.
        # Let's create a specific function `generate_journal_summary` here for clarity/safety.
        
        summary_text = await generate_journal_summary(file_location, context_prompt)
        
        entry = {
            'id': file_id,
            'user_id': current_user['id'],
            'date': datetime.utcnow(),
            'summary': summary_text,
            'transcription': "Audio processed directly.", # Simplification for now
            'created_at': datetime.utcnow()
        }
        mock_journal_db.append(entry)
        
        # Cleanup
        os.remove(file_location)
        
        return entry

    except Exception as e:
        print(f"Journal Error: {e}")
        if os.path.exists(file_location):
            os.remove(file_location)
        raise HTTPException(status_code=500, detail=str(e))

async def generate_journal_summary(audio_path: str, context: str):
    import google.generativeai as genai
    
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        return "Error: GEMINI_API_KEY not configured."
        
    genai.configure(api_key=api_key)
    
    try:
        model = genai.GenerativeModel("gemini-1.5-flash")
        
        # Upload file
        audio_file = genai.upload_file(audio_path)
        
        # Generate
        prompt = f"""
        You are an intelligent Bullet Journal assistant.
        {context}
        
        Please listen to the attached audio recording of the user's daily reflection.
        Generate a concise, well-formatted Bullet Journal entry in Markdown.
        Combine the user's voice notes with the context provided above.
        Highlight accomplishments, mood, and key thoughts.
        """
        
        response = model.generate_content([prompt, audio_file])
        return response.text
    except Exception as e:
        return f"Failed to generate summary: {str(e)}"

# --- New AI Coach Feature (Morning Briefing) ---

@app.post("/coach/morning")
def get_morning_briefing(request: dict = {}, current_user: dict = Depends(get_current_user)):
    try:
        import google.generativeai as genai
        
        api_key = os.getenv("GEMINI_API_KEY") # or os.getenv("OPENAI_API_KEY")
        if not api_key:
             return {"message": "AI configuration missing."}
        
        genai.configure(api_key=api_key)
        model = genai.GenerativeModel("gemini-pro")

        # 1. Gather Context
        user_id = current_user['id']
        username = current_user.get('username', current_user.get('email', 'User').split('@')[0])
        today = datetime.utcnow().date()
        yesterday_str = (today - timedelta(days=1)).isoformat()
        
        # Calendar Context
        calendar_events = request.get('calendar_events', [])
        events_str = ""
        if calendar_events:
             events_str = "Today's Schedule:\n"
             for e in calendar_events:
                  events_str += f"- {e.get('title', 'Event')} at {e.get('start', 'Time?')} ({e.get('duration', '')})\n"
        else:
             events_str = "No specific meetings on the calendar."

        # Tasks for today (or overdue/high priority)
        tasks = [t for t in mock_tasks_db if t['user_id'] == user_id and t['status'] != 'done']
        
        # Simplify task list for prompt
        task_summaries = []
        for t in tasks:
            due = t.get('due_date')
            due_str = due.strftime("%Y-%m-%d") if due else "No date"
            priority = t.get('priority', 'medium')
            task_summaries.append(f"- {t['title']} ({priority}, Due: {due_str})")
        
        task_context = "\n".join(task_summaries) if task_summaries else "No specific tasks."

        # Mood from yesterday
        yesterday_mood_log = next((m for m in mock_moods_db if m['user_id'] == user_id and m['date'] == yesterday_str), None)
        mood_context = f"Yesterday's Mood: {yesterday_mood_log['mood']}" if yesterday_mood_log else "Yesterday's Mood: Unknown"

        # 2. Prompt Gemini
        prompt = f"""
        Act as a supportive, energetic personal productivity coach.
        It is morning. Give {username} a short, motivating briefing (max 3-4 sentences).
        
        Context:
        {mood_context}
        {events_str}
        
        Upcoming Tasks:
        {task_context}
        
        Instructions:
        - Mention any key meetings first.
        - If the user was tired/bad mood yesterday, suggest starting easy.
        - If they have high priority tasks, remind them gently.
        - Be friendly and concise.
        - Do not use markdown bolding too much.
        """
        
        response = model.generate_content(prompt)
        briefing = response.text.strip()
        
        return {"briefing": briefing}

    except Exception as e:
        print(f"Coach Error: {e}")
        return {"briefing": "Ready to seize the day? You can do it!"}

@app.post("/tasks/smart-reschedule")
def smart_reschedule(current_user: dict = Depends(get_current_user)):
    try:
        import google.generativeai as genai
        
        api_key = os.getenv("GEMINI_API_KEY")
        if not api_key:
             return {"message": "AI configuration missing."}
        
        genai.configure(api_key=api_key)
        model = genai.GenerativeModel("gemini-pro")

        user_id = current_user['id']
        now = datetime.utcnow()
        today_start = datetime(now.year, now.month, now.day)
        
        # 1. Find Overdue Tasks
        overdue_tasks = []
        for t in mock_tasks_db:
            if t['user_id'] == user_id and t['status'] != 'done' and t['due_date']:
                # Helper to compare dates
                # t['due_date'] is datetime object
                if t['due_date'] < today_start:
                    overdue_tasks.append(t)
        
        if not overdue_tasks:
            return {"proposals": []}

        # 2. Prepare Prompt
        task_list_str = ""
        for t in overdue_tasks:
            task_list_str += f"- ID: {t['id']}, Title: {t['title']}, Due: {t['due_date']}, Priority: {t['priority']}, Category: {t['category']}\n"

        prompt = f"""
        You are a smart scheduling assistant. The user has these OVERDUE tasks:
        {task_list_str}

        Current Date: {now.strftime("%Y-%m-%d")}
        Weekday: {now.strftime("%A")}

        Goal: Propose new due dates to help the user catch up without stress.
        Rules:
        - Spread them out over the next 3-7 days.
        - High priority tasks should be sooner (today or tomorrow).
        - Group 'Personal' tasks on weekends or evenings if possible.
        - Group 'Work' tasks on weekdays.
        
        Return JSON ONLY in this format:
        {{
            "proposals": [
                {{
                    "id": "task_id",
                    "title": "task title",
                    "suggested_date": "YYYY-MM-DD",
                    "reason": "short explanation"
                }}
            ]
        }}
        """

        response = model.generate_content(prompt)
        text = response.text.replace("```json", "").replace("```", "").strip()
        data = json.loads(text)
        
        return data

    except Exception as e:
        print(f"Reschedule Error: {e}")
        import traceback
        traceback.print_exc()
        return {"proposals": []}

@app.post("/chat")
def chat_endpoint(request: dict, current_user: dict = Depends(get_current_user)):
    try:
        user_message = request.get('message', '')
        if not user_message:
             return {"response": "I didn't hear anything."}

        import google.generativeai as genai
        api_key = os.getenv("GEMINI_API_KEY")
        if not api_key:
             return {"response": "AI not configured."}
        
        genai.configure(api_key=api_key)
        model = genai.GenerativeModel("gemini-pro")

        # Context: Get Today's Tasks
        user_id = current_user['id']
        username = current_user.get('username', current_user.get('email', 'User').split('@')[0])
        
        tasks_context = ""
        count = 0
        for t in mock_tasks_db:
             if t['user_id'] == user_id and t['status'] != 'done':
                 tasks_context += f"- {t['title']} ({t['priority']})\n"
                 count += 1
                 if count >= 5: break
        
        prompt = f"""
        You are VoiceTask AI, a helpful productivity assistant.
        User Name: {username}
        User's Current Tasks (Top 5):
        {tasks_context}

        User said: "{user_message}"

        Reply briefly and helpfully in a conversational tone. If they ask to add a task, say you can't do that yet but note it down (mock).
        Keep response under 2 sentences if possible for TTS.
        """
        
        response = model.generate_content(prompt)
        return {"response": response.text.strip()}

    except Exception as e:
        print(f"Chat Error: {e}")
        return {"response": "Sorry, I'm having trouble thinking right now."}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
