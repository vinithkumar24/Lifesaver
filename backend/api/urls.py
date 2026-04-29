from django.urls import path
from . import views

urlpatterns = [
    # Auth
    path("api/auth/signup", views.signup),
    path("api/auth/login", views.login),
    path("api/auth/verify-email", views.verify_email),
    path("api/auth/verify-status", views.verify_status),
    path("api/auth/resend-verification", views.resend_verification),

    # Emergency trips
    path("api/emergencies/start", views.emergency_start),
    path("api/emergencies/end", views.emergency_end),
    path("api/trips/me", views.trips_me),
    path("api/signals", views.signals_me),
    path("api/profile/me", views.profile_me),

    # Admin (web dashboard + APIs)
    path("api/admin/users", views.admin_users),
    path("api/admin/emergencies/active", views.admin_emergencies_active),

    # Web dashboard
    path("admin-dashboard", views.admin_dashboard),
]