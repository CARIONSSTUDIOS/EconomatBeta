from django.urls import path
from .views import BrandingView, WipeDatabaseView, DataRestoreView

urlpatterns = [
    path('branding/', BrandingView.as_view()),
    path('wipe/', WipeDatabaseView.as_view()),
    # WHEN/WHY: data restore (admin + password), on an empty stock only.
    path('restore/', DataRestoreView.as_view()),
]