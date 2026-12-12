from django.urls import path

from apps.common import health
from apps.operators import views as signin
from apps.registry import views

# The console's pages. Only reachable through the private network.
urlpatterns = [
    path('health/live', health.live),
    path('health/ready', health.ready),
    path('login/', signin.sign_in),
    path('login/code/', signin.sign_in_code),
    path('logout/', signin.sign_out),
    path('', views.restaurant_list),
    path('restaurants/new/', views.restaurant_new),
    path('restaurants/<str:pk>/', views.restaurant_detail),
    path('restaurants/<str:pk>/check/', views.check),
    path('restaurants/<str:pk>/owner/create/', views.owner_create),
    path('restaurants/<str:pk>/owner/refresh/', views.owner_refresh),
    path('restaurants/<str:pk>/owner/confirm/', views.owner_confirm),
    path('restaurants/<str:pk>/owner/refuse/', views.owner_refuse),
    path('restaurants/<str:pk>/keys/new/', views.key_new),
    path('restaurants/<str:pk>/keys/<int:key_pk>/revoke/', views.key_revoke),
    path('restaurants/<str:pk>/activations/<str:activation_pk>/revoke/', views.activation_revoke),
    path('restaurants/<str:pk>/agreements/new/', views.agreement_new),
    path('restaurants/<str:pk>/agreements/<int:agreement_pk>/document/', views.agreement_document),
    path('events/', views.event_list),
]
