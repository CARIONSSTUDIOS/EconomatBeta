from django.urls import path

from .views import (
    DeviceRevokeView, DevicesView, OwnerConfirmView, OwnerRefuseView, OwnerStateView, OwnerView, StatusView,
)

# Never reachable through Caddy: only the console, on the same machine.
urlpatterns = [
    path('status/', StatusView.as_view()),
    path('owner/', OwnerView.as_view()),
    path('owner/state/', OwnerStateView.as_view()),
    path('owner/confirm/', OwnerConfirmView.as_view()),
    path('owner/refuse/', OwnerRefuseView.as_view()),
    path('devices/', DevicesView.as_view()),
    path('devices/revoke/', DeviceRevokeView.as_view()),
]
