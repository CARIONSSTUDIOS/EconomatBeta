from django.urls import path

from .views import LocationContentsView, LocationDetailView, LocationListCreateView

urlpatterns = [
    path('', LocationListCreateView.as_view()),
    path('<int:pk>/', LocationDetailView.as_view()),
    path('<int:pk>/contents/', LocationContentsView.as_view()),
]
