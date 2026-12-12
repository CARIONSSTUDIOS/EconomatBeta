from django.urls import path

from .views import MovementListCreateView

urlpatterns = [
    path('', MovementListCreateView.as_view()),
]
