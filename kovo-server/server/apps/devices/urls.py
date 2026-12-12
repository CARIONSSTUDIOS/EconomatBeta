from django.urls import path

from .views import DeviceDetailView, DeviceListView, DeviceRevokeView, EnrolView

urlpatterns = [
    path('enrol/', EnrolView.as_view()),
    path('', DeviceListView.as_view()),
    path('<str:pk>/', DeviceDetailView.as_view()),
    path('<str:pk>/revoke/', DeviceRevokeView.as_view()),
]
