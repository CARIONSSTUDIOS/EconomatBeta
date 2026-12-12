from django.urls import path

from .views import AccountsExportView, AccountsRestoreView, DataExportView, DataRestoreView

urlpatterns = [
    path('accounts/export/', AccountsExportView.as_view()),
    path('accounts/restore/', AccountsRestoreView.as_view()),
    path('data/export/', DataExportView.as_view()),
    path('data/restore/', DataRestoreView.as_view()),
]
