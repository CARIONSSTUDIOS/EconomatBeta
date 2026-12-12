from django.urls import path

from apps.activation import views
from apps.common import health

# The public activation service: nothing else is mounted in this process.
urlpatterns = [
    path('', views.page),
    path('activate.js', views.script),
    path('api/activate/', views.activate),
    path('api/locate/', views.locate),
    path('health/live', health.live),
    path('health/ready', health.ready),
]

handler404 = 'apps.activation.views.not_found'
handler500 = 'apps.activation.views.server_error'
