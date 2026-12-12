from django.urls import path

from .views import AuditLogView, PublicSettingsView, ResetView, SettingsView, SupportAccessView

urlpatterns = [
    path('settings/public/', PublicSettingsView.as_view()),
    path('settings/', SettingsView.as_view()),
    path('support-access/', SupportAccessView.as_view()),
    path('audit/', AuditLogView.as_view()),
    path('reset/', ResetView.as_view()),
]
