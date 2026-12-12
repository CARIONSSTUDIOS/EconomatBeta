from django.urls import include, path

from apps.articles.views import StockSummaryView, SyncView
from apps.batches.views import ScanView
from apps.deliveries.views import PriceHistoryView, PurchaseListView
from apps.system import health

# No Django /admin/: the API is the only way in.
urlpatterns = [
    path('api/health/live', health.live),
    path('api/health/ready', health.ready),
    path('api/accounts/', include('apps.accounts.urls')),
    path('api/system/', include('apps.system.urls')),
    path('api/categories/', include('apps.categories.urls')),
    path('api/suppliers/', include('apps.suppliers.urls')),
    path('api/locations/', include('apps.locations.urls')),
    path('api/articles/', include('apps.articles.urls')),
    path('api/batches/', include('apps.batches.urls')),
    path('api/movements/', include('apps.movements.urls')),
    path('api/deliveries/', include('apps.deliveries.urls')),
    path('api/alerts/', include('apps.alerts.urls')),
    path('api/backup/', include('apps.backup.urls')),
    path('api/devices/', include('apps.devices.urls')),
    # The console's routes. Caddy refuses them from the internet.
    path('api/platform/', include('apps.platform.urls')),
    path('api/scan/', ScanView.as_view()),
    path('api/stock/summary/', StockSummaryView.as_view()),
    path('api/sync/', SyncView.as_view()),
    path('api/purchases/', PurchaseListView.as_view()),
    path('api/purchases/prices/', PriceHistoryView.as_view()),
]

handler404 = 'apps.common.errors.not_found'
handler500 = 'apps.common.errors.server_error'
