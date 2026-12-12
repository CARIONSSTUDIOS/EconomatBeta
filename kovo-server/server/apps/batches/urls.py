from django.urls import path

from .views import BatchCorrectView, BatchDecisionView, BatchDetailView, BatchListView

urlpatterns = [
    path('', BatchListView.as_view()),
    path('<int:pk>/', BatchDetailView.as_view()),
    path('<int:pk>/correct/', BatchCorrectView.as_view()),
    path('<int:pk>/decision/', BatchDecisionView.as_view()),
]
