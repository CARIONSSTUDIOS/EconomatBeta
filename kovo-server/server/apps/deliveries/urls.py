from django.urls import path

from .views import DeliveryCodesView, DeliveryDetailView, DeliveryListCreateView, PriceHintView

urlpatterns = [
    path('', DeliveryListCreateView.as_view()),
    path('<int:pk>/', DeliveryDetailView.as_view()),
    path('codes/', DeliveryCodesView.as_view()),
    path('price-hint/', PriceHintView.as_view()),
]
