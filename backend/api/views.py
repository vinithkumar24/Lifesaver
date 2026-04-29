import hashlib
import json
import os
import secrets
from datetime import datetime, timedelta
from typing import Any, Dict, Optional, Tuple

import bcrypt
import jwt
from bson import ObjectId
from django.conf import settings
from django.http import JsonResponse
from django.shortcuts import render
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_http_methods
from django.utils import timezone
from pymongo import MongoClient

# ─── MongoDB collections ───
MONGO_COLLECTION_USERS = "users"
MONGO_COLLECTION_VERIFICATIONS = "email_verifications"
MONGO_COLLECTION_TRIPS = "trips"

# ─── Helpers ───
def _get_env(name: str, default: str = "") -> str:
    return os.environ.get(name, getattr(settings, name, default))

def _get_mongo_client() -> MongoClient:
    uri = _get_env("MONGO_URI")
    if not uri:
        raise RuntimeError("MONGO_URI is not set. Add it to backend/.env or environment variables.")
    return MongoClient(uri)

def _get_mongo_db_name() -> str:
    uri = _get_env("MONGO_URI")
    if "mongodb" not in uri:
        return "lifesaver"
    try:
        from pymongo.uri_parser import parse_uri
        db = parse_uri(uri).get("database")
        if db:
            return db
    except Exception:
        pass
    return "lifesaver"

def _db():
    client = _get_mongo_client()
    return client[_get_mongo_db_name()]

def _users_col(): return _db()[MONGO_COLLECTION_USERS]
def _verifications_col(): return _db()[MONGO_COLLECTION_VERIFICATIONS]
def _trips_col(): return _db()[MONGO_COLLECTION_TRIPS]

def _json_body(request) -> Dict[str, Any]:
    if request.body:
        try:
            return json.loads(request.body.decode("utf-8"))
        except Exception:
            return {}
    return dict(request.POST)

def _vehicle_normalize(v: str) -> str:
    return (v or "").strip().upper().replace(" ", "")

def _hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()

def _create_access_token(user: Dict[str, Any]) -> str:
    secret = _get_env("JWT_SECRET", "change-me")
    exp_minutes = 60 * 24  # 24 hours
    payload = {
        "sub": str(user["_id"]),
        "role": user.get("role", "user"),
        "email": user.get("email", ""),
        "exp": datetime.utcnow() + timedelta(minutes=exp_minutes),
    }
    return jwt.encode(payload, secret, algorithm="HS256")

def _auth_user_from_request(request) -> Tuple[Optional[Dict[str, Any]], Optional[str]]:
    auth_header = request.headers.get("Authorization", "")
    if not auth_header.startswith("Bearer "):
        return None, "Missing or invalid Authorization header"
    token = auth_header.split(" ", 1)[1].strip()
    try:
        secret = _get_env("JWT_SECRET", "change-me")
        payload = jwt.decode(token, secret, algorithms=["HS256"])
        user_id = payload.get("sub")
        if not user_id:
            return None, "Invalid token payload"
        user = _users_col().find_one({"_id": ObjectId(user_id)})
        if not user:
            return None, "User not found"
        return user, None
    except jwt.ExpiredSignatureError:
        return None, "Token expired"
    except Exception as e:
        return None, f"Invalid token: {e}"

def _require_admin(request) -> Tuple[Optional[Dict[str, Any]], Optional[str]]:
    user, err = _auth_user_from_request(request)
    if err:
        return None, err
    if user.get("role") != "admin":
        return None, "Admin role required"
    return user, None

def _email_send_verification(email: str, token: str) -> Dict[str, Any]:
    provider_key = _get_env("EMAIL_PROVIDER_API_KEY")
    from_email = _get_env("FROM_EMAIL")
    base_url = _get_env("APP_BASE_URL", "http://localhost:8000").rstrip("/")
    if not provider_key or not from_email:
        return {"ok": False, "reason": "EMAIL_PROVIDER_API_KEY/FROM_EMAIL not configured", "token": token}
    import requests
    verify_url = f"{base_url}/api/auth/verify-email?token={token}"
    subject = "Verify your Lifesaver account"
    html = f"<a href='{verify_url}'>Verify Email</a>"
    resp = requests.post(
        "https://api.resend.com/emails",
        headers={"Authorization": f"Bearer {provider_key}"},
        json={"from": from_email, "to": [email], "subject": subject, "html": html},
        timeout=20,
    )
    try:
        return {"ok": resp.status_code < 300, "status": resp.status_code, "data": resp.json()}
    except Exception:
        return {"ok": resp.status_code < 300, "status": resp.status_code, "data": resp.text}

# ─── Auth views ───
@csrf_exempt
@require_http_methods(["POST"])
def signup(request):
    try:
        body = _json_body(request)
        username = (body.get("username") or "").strip()
        vehicle_number = _vehicle_normalize(body.get("vehicle_number") or "")
        email = (body.get("email") or "").strip().lower()
        password = body.get("password") or ""
        
        if not username or not vehicle_number or not email or not password:
            return JsonResponse({"error": "username, vehicle_number, email, password required"}, status=400)
            
        pw_hash = bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")
        
        existing_user = _users_col().find_one({"email": email})
        if existing_user:
            user_id = existing_user["_id"]
            _users_col().update_one({"_id": user_id}, {"$set": {
                "username": username,
                "vehicle_number": vehicle_number,
                "password_hash": pw_hash,
                "is_verified": True,
            }})
        else:
            user_id = _users_col().insert_one({
                "username": username,
                "vehicle_number": vehicle_number,
                "email": email,
                "password_hash": pw_hash,
                "is_verified": True, # Automatically verified as per user request
                "role": "user",
                "created_at": timezone.now(),
            }).inserted_id
        
        return JsonResponse({"ok": True, "user_id": str(user_id)}, status=201)
    except Exception as e:
        import traceback
        with open("error_log.txt", "w") as f:
            f.write(traceback.format_exc())
        return JsonResponse({"error": f"Server error: {str(e)}", "details": str(e)}, status=500)

@csrf_exempt
@require_http_methods(["POST"])
def login(request):
    body = _json_body(request)
    email = (body.get("email") or "").strip().lower()
    password = body.get("password") or ""
    if not password:
        return JsonResponse({"error": "password required"}, status=400)
        
    admin_email = _get_env("ADMIN_EMAIL", "").strip().lower()
    user = _users_col().find_one({"email": email})
    
    if email == admin_email and email:
        if not user:
            # Check against ADMIN_PASSWORD from env
            admin_pw = _get_env("ADMIN_PASSWORD", "")
            if password == admin_pw:
                pw_hash = bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")
                user_id = _users_col().insert_one({
                    "username": _get_env("ADMIN_USERNAME", "Admin").strip(),
                    "vehicle_number": _get_env("ADMIN_VEHICLE_NUMBER", "").strip(),
                    "email": email,
                    "password_hash": pw_hash,
                    "is_verified": True,
                    "role": "admin",
                    "created_at": timezone.now(),
                }).inserted_id
                user = _users_col().find_one({"_id": user_id})
            else:
                return JsonResponse({"error": "Invalid admin credentials"}, status=401)
        else:
            if not bcrypt.checkpw(password.encode("utf-8"), user["password_hash"].encode("utf-8")):
                return JsonResponse({"error": "Invalid credentials"}, status=401)
            # Ensure the user has the admin role if they used the admin email
            if user.get("role") != "admin":
                _users_col().update_one({"_id": user["_id"]}, {"$set": {"role": "admin"}})
                user["role"] = "admin"
    else:
        if not user or not bcrypt.checkpw(password.encode("utf-8"), user["password_hash"].encode("utf-8")):
            return JsonResponse({"error": "Invalid credentials"}, status=401)

    token = _create_access_token(user)
    return JsonResponse({
        "ok": True, 
        "access_token": token,
        "user": {
            "id": str(user["_id"]),
            "username": user.get("username", ""),
            "email": user.get("email", ""),
            "role": user.get("role", "user")
        }
    })

@csrf_exempt
@require_http_methods(["GET"])
def verify_email(request):
    return JsonResponse({"ok": True})

@csrf_exempt
@require_http_methods(["GET"])
def verify_status(request):
    return JsonResponse({"ok": True})

@csrf_exempt
@require_http_methods(["POST"])
def resend_verification(request):
    return JsonResponse({"ok": True})

# ─── Emergency views ───
@csrf_exempt
@require_http_methods(["POST"])
def emergency_start(request):
    user, err = _auth_user_from_request(request)
    if err: return JsonResponse({"error": err}, status=401)
    body = _json_body(request)
    source = body.get("source")
    destination = body.get("destination")
    lat = body.get("lat")
    lng = body.get("lng")
    if not source or not destination or lat is None or lng is None:
        return JsonResponse({"error": "source, destination, lat, lng required"}, status=400)
    trip_id = _trips_col().insert_one({
        "user_id": user["_id"], "source": source, "destination": destination, 
        "status": "active", "last_location": {"lat": lat, "lng": lng, "ts": timezone.now()},
        "start_time": timezone.now()
    }).inserted_id
    return JsonResponse({"ok": True, "trip_id": str(trip_id)})

@csrf_exempt
@require_http_methods(["POST"])
def emergency_end(request):
    user, err = _auth_user_from_request(request)
    if err: return JsonResponse({"error": err}, status=401)
    
    body = _json_body(request)
    trip_id = body.get("trip_id")
    if not trip_id:
        return JsonResponse({"error": "trip_id required"}, status=400)
    
    try:
        from bson.errors import InvalidId
        _trips_col().update_one({"_id": ObjectId(trip_id), "user_id": user["_id"]}, {"$set": {"status": "completed"}})
    except Exception as e:
         return JsonResponse({"error": str(e)}, status=400)
         
    return JsonResponse({"ok": True})

@csrf_exempt
@require_http_methods(["GET"])
def trips_me(request):
    return JsonResponse({"ok": True, "trips": []})

# ─── Admin views ───
@csrf_exempt
@require_http_methods(["GET"])
def admin_users(request):
    return JsonResponse({"ok": True, "users": []})

@csrf_exempt
@require_http_methods(["GET"])
def admin_emergencies_active(request):
    user, err = _auth_user_from_request(request)
    if err or user.get("role") != "admin":
        return JsonResponse({"error": "Unauthorized"}, status=403)
        
    trips_cursor = _trips_col().find({"status": "active"})
    trips = []
    for t in trips_cursor:
        u = _users_col().find_one({"_id": t["user_id"]})
        if u:
            trips.append({
                "trip_id": str(t["_id"]),
                "username": u.get("username", ""),
                "vehicle_number": u.get("vehicle_number", ""),
                "source": t.get("source", ""),
                "destination": t.get("destination", ""),
                "last_location": t.get("last_location", {})
            })
    return JsonResponse({"ok": True, "active_trips": trips})

def admin_dashboard(request):
    return render(request, "admin_dashboard.html")

# ─── Missing views causing errors ───
@csrf_exempt
@require_http_methods(["GET"])
def signals_me(request):
    # Dummy signals for testing
    signals = [{"id": "SIG-01", "state": "green", "wait": 5}]
    return JsonResponse({"ok": True, "signals": signals})

@csrf_exempt
@require_http_methods(["GET"])
def profile_me(request):
    user, err = _auth_user_from_request(request)
    if err: return JsonResponse({"error": err}, status=401)
    return JsonResponse({"ok": True, "profile": {"username": user.get("username", ""), "email": user.get("email", "")}})