import os

import bcrypt
from bson import ObjectId
from django.conf import settings
from django.core.management.base import BaseCommand
from dotenv import find_dotenv, load_dotenv
from pymongo import MongoClient


class Command(BaseCommand):
    help = "Create an initial admin user in MongoDB (for web dashboard demo)."

    def handle(self, *args, **options):
        # Load .env automatically if present.
        load_dotenv(find_dotenv(usecwd=True))

        mongo_uri = os.environ.get("MONGO_URI", "")
        jwt_secret = os.environ.get("JWT_SECRET", "")
        if not mongo_uri:
            raise RuntimeError("Set MONGO_URI in your backend environment or .env file.")
        if not jwt_secret:
            self.stdout.write(self.style.WARNING("JWT_SECRET not set; JWT may fail until configured."))

        admin_username = os.environ.get("ADMIN_USERNAME", "").strip()
        admin_email = os.environ.get("ADMIN_EMAIL", "").strip().lower()
        admin_vehicle = os.environ.get("ADMIN_VEHICLE_NUMBER", "").strip()
        admin_password = os.environ.get("ADMIN_PASSWORD", "")

        if not admin_username or not admin_email or not admin_vehicle or not admin_password:
            raise RuntimeError(
                "Missing ADMIN_USERNAME/ADMIN_EMAIL/ADMIN_VEHICLE_NUMBER/ADMIN_PASSWORD in environment."
            )

        client = MongoClient(mongo_uri)
        # mongodb URI usually ends with /<db>?...
        db_name = mongo_uri.split("/", 3)[-1].split("?", 1)[0] or "lifesaver"
        db = client[db_name]

        users = db["users"]

        existing = users.find_one({"email": admin_email})
        if existing:
            self.stdout.write(self.style.SUCCESS(f"Admin already exists: {admin_email}"))
            return

        password_hash = bcrypt.hashpw(admin_password.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")

        inserted_id = users.insert_one(
            {
                "username": admin_username,
                "vehicle_number": admin_vehicle.replace(" ", "").upper(),
                "email": admin_email,
                "password_hash": password_hash,
                "is_verified": True,
                "role": "admin",
                "created_at": __import__("datetime").datetime.utcnow(),
            }
        ).inserted_id

        self.stdout.write(self.style.SUCCESS(f"Admin created successfully. _id={inserted_id}"))

