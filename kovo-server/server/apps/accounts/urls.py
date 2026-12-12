from django.urls import path

from .views import (
    ChangePasswordView, LoginView, LogoutView, MeView, MyPhotoView, RegisterView, RestorePasswordView,
    TermsView, TokenRefreshView, UserDetailView, UserListCreateView, UserPhotoView,
)

urlpatterns = [
    path('login/', LoginView.as_view()),
    path('logout/', LogoutView.as_view()),
    path('token/refresh/', TokenRefreshView.as_view()),
    path('register/', RegisterView.as_view()),
    path('restore-password/', RestorePasswordView.as_view()),
    path('me/', MeView.as_view()),
    path('me/photo/', MyPhotoView.as_view()),
    path('terms/', TermsView.as_view()),
    path('change-password/', ChangePasswordView.as_view()),
    path('', UserListCreateView.as_view()),
    path('<int:pk>/', UserDetailView.as_view()),
    path('<int:pk>/photo/', UserPhotoView.as_view()),
]
