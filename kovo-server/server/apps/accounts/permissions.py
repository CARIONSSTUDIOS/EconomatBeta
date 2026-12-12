from rest_framework.exceptions import PermissionDenied
from rest_framework.permissions import BasePermission

# The rights an account can hold. Admins hold them all.
# `manage_users` and `approve_accounts` are kept for the screens; on the server
# managing accounts stays reserved to admins.
ALL_APP_PERMISSIONS = [
    'manage_users', 'approve_accounts', 'edit_stock', 'edit_lots',
    'edit_thresholds', 'edit_expiration_dates', 'validate_deliveries',
    'view_all_alerts', 'manage_categories', 'view_history', 'view_prices',
]

# Used when an account's own list is empty.
ROLE_DEFAULT_PERMISSIONS = {
    'admin': ALL_APP_PERMISSIONS,
    'econome': [
        'edit_stock', 'edit_lots', 'edit_thresholds', 'edit_expiration_dates',
        'validate_deliveries', 'view_all_alerts', 'manage_categories', 'view_history',
        'view_prices',
    ],
    'cook': ['edit_stock'],
}


def effective_permissions(user):
    if getattr(user, 'role', '') == 'admin':
        return list(ALL_APP_PERMISSIONS)
    explicit = [p for p in (getattr(user, 'permissions', None) or []) if p in ALL_APP_PERMISSIONS]
    held = explicit or list(ROLE_DEFAULT_PERMISSIONS.get(getattr(user, 'role', ''), []))
    # Receiving a delivery means typing its prices, so whoever validates
    # deliveries also sees them.
    if 'validate_deliveries' in held and 'view_prices' not in held:
        held.append('view_prices')
    return held


def user_has_any_permission(user, permissions):
    """True for an active admin, or anyone holding ANY of `permissions`."""
    if not (user and user.is_authenticated):
        return False
    if user.role == 'admin':
        return True
    held = effective_permissions(user)
    return any(permission in held for permission in permissions)


def require_any(user, *permissions):
    """For rights that depend on what is sent (e.g. a correction of the
    quantity vs. of the expiry date)."""
    if not user_has_any_permission(user, permissions):
        raise PermissionDenied(detail='Missing permission for this action', code='missing_permission')


class IsAdmin(BasePermission):
    message = 'Reserved to administrators'
    code = 'admin_only'

    def has_permission(self, request, view):
        user = request.user
        return bool(user and user.is_authenticated and user.role == 'admin')


class HasAnyAppPermission(BasePermission):
    """Used from get_permissions(), which returns instances:
        return [IsAuthenticated(), HasAnyAppPermission('edit_lots', 'edit_stock')]
    """

    message = 'Missing permission for this action'
    code = 'missing_permission'

    def __init__(self, *permissions):
        self.permissions = permissions

    def has_permission(self, request, view):
        return user_has_any_permission(request.user, self.permissions)


def any_of(*permissions):
    """The same check as a class, for `permission_classes`:
        permission_classes = [IsAuthenticated, any_of('validate_deliveries')]
    """
    class AnyOf(HasAnyAppPermission):
        def __init__(self):
            super().__init__(*permissions)
    return AnyOf
