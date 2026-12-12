from django.urls import path

from .views import AlertListView, AlertReadAllView, AlertReadView

urlpatterns = [
    path('', AlertListView.as_view()),
    path('<int:pk>/read/', AlertReadView.as_view()),
    path('read-all/', AlertReadAllView.as_view()),
]
