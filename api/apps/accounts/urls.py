from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView
from .views import (
    LoginView, LogoutView, UserListCreateView, UserDetailView, MeView, RegisterView,
    ChangePasswordView, AccountsExportView, AccountsRestoreView, RestorePasswordView,
)

urlpatterns = [
    path('login/', LoginView.as_view()),
    # WHEN/WHY: clears the single active session so the user can log in again.
    path('logout/', LogoutView.as_view()),
    # WHEN/WHY: public account-request endpoint for the frontend "Demande" flow.
    path('register/', RegisterView.as_view()),
    # WHEN/WHY: self-service password change (verifies current password).
    path('change-password/', ChangePasswordView.as_view()),
    path('me/', MeView.as_view()),
    # WHEN/WHY: accounts export, protected by the admin's password.
    path('export/', AccountsExportView.as_view()),
    # WHEN/WHY: accounts restore (admin + password), then each owner chooses
    # a new password from the login screen.
    path('restore/', AccountsRestoreView.as_view()),
    path('restore-password/', RestorePasswordView.as_view()),
    path('token/refresh/', TokenRefreshView.as_view()),
    path('', UserListCreateView.as_view()),
    path('<int:pk>/', UserDetailView.as_view()),
]