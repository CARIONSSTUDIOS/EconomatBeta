"""The console's pages: register restaurants, give out activation keys,
confirm owners, revoke devices. Everything that touches the server itself
(databases, services, files) is done by kovoctl, which these pages name."""
from django.conf import settings
from django.contrib import messages
from django.http import HttpResponse
from django.shortcuts import get_object_or_404, redirect, render
from django.views.decorators.http import require_http_methods, require_POST, require_safe

from . import keys, services
from .forms import AgreementFields, KeyForm, RegisterForm
from .models import Activation, ActivationKey, Agreement, Event, Restaurant, Status
from .platform import PlatformError


def _operator(request):
    return request.user.name


def _restaurant(pk):
    return get_object_or_404(Restaurant, pk=pk)


@require_safe
def restaurant_list(request):
    return render(request, 'console/restaurants.html', {'restaurants': Restaurant.objects.all()})


@require_http_methods(['GET', 'POST'])
def restaurant_new(request):
    form = RegisterForm(request.POST or None, request.FILES or None)
    if request.method == 'POST' and form.is_valid():
        try:
            restaurant = services.register(form.cleaned_data, form.cleaned_data['signed_copy'], _operator(request))
        except services.ValidationError as exc:
            form.add_error('signed_copy', exc)
        else:
            messages.success(request, f'{restaurant.name} is registered.')
            return redirect(f'/restaurants/{restaurant.pk}/')
    return render(request, 'console/restaurant_new.html', {'form': form, 'domain': settings.KOVO_DOMAIN})


def _next_step(restaurant):
    """What the operator does next, in one sentence (and the command, if any)."""
    slug = restaurant.slug
    if restaurant.status == Status.REGISTERED:
        return 'Install it on the server.', f'sudo kovoctl install {slug}'
    if restaurant.status == Status.PROVISIONED:
        return 'Its database exists, but the install did not finish. Run it again.', f'sudo kovoctl install {slug}'
    if restaurant.status == Status.SUSPENDED:
        return 'Suspended: its server is stopped and its data kept.', f'sudo kovoctl resume {slug}'
    if restaurant.status == Status.CLOSED:
        return (f'Closed. Its data is deleted after {restaurant.delete_after:%Y-%m-%d}.',
                f'sudo kovoctl remove {slug}')
    if restaurant.status == Status.DELETED:
        return 'Deleted: its database and its files are gone.', ''
    if not restaurant.owner_status:
        return "Create the owner's account (below).", ''
    if restaurant.owner_status == 'to_restore':
        return (f'Waiting for {restaurant.owner_name} to choose a password: they sign in at {restaurant.url} '
                'with their e-mail, and are asked to choose one.', '')
    if restaurant.owner_status == 'restored':
        return (f'{restaurant.owner_name} chose a password. Call them to check it was really them, '
                'then confirm (below).', '')
    if restaurant.owner_confirmed_at is None and restaurant.owner_status == 'active':
        return 'The owner can sign in. Make an activation key for their devices.', ''
    return 'Ready. Make activation keys for its devices when needed.', ''


@require_safe
def restaurant_detail(request, pk):
    restaurant = _restaurant(pk)
    step, command = _next_step(restaurant)
    return render(request, 'console/restaurant.html', {
        'restaurant': restaurant,
        'step': step,
        'command': command,
        'keys': restaurant.keys.all(),
        'activations': restaurant.activations.select_related('key'),
        'agreements': restaurant.agreements.order_by('-signed_on', '-id'),
        'events': restaurant.events.all()[:50],
        'key_form': KeyForm(),
        'can_make_keys': restaurant.status in (Status.PROVISIONED, Status.ACTIVE),
        'has_server': restaurant.status in (Status.ACTIVE, Status.SUSPENDED, Status.PROVISIONED),
    })


def _platform_action(request, pk, action, done):
    restaurant = _restaurant(pk)
    try:
        action(restaurant)
    except PlatformError as exc:
        messages.error(request, f'The restaurant server refused or did not answer: {exc.detail} ({exc.code}).')
    except services.ActionRefused as exc:
        messages.error(request, str(exc))
    else:
        messages.success(request, done)
    return redirect(f'/restaurants/{restaurant.pk}/')


@require_POST
def check(request, pk):
    return _platform_action(request, pk, services.check_server, 'The server answered.')


@require_POST
def owner_create(request, pk):
    return _platform_action(request, pk, lambda r: services.create_owner(r, _operator(request)),
                            "The owner's account exists. They now choose their password.")


@require_POST
def owner_refresh(request, pk):
    return _platform_action(request, pk, services.refresh_owner, "Owner's state updated.")


@require_POST
def owner_confirm(request, pk):
    return _platform_action(request, pk, lambda r: services.confirm_owner(r, _operator(request)),
                            'Owner confirmed: they can sign in as administrator.')


@require_POST
def owner_refuse(request, pk):
    return _platform_action(request, pk, lambda r: services.refuse_owner(r, _operator(request)),
                            'Refused: the password is removed, and the owner chooses one again.')


@require_POST
def key_new(request, pk):
    restaurant = _restaurant(pk)
    form = KeyForm(request.POST)
    if not form.is_valid():
        messages.error(request, 'Check the key settings: ' + '; '.join(
            f'{field}: {" ".join(errors)}' for field, errors in form.errors.items()))
        return redirect(f'/restaurants/{restaurant.pk}/')
    try:
        stored, plain = services.create_key(restaurant, _operator(request), form.cleaned_data['label'],
                                            form.expires_at(), form.cleaned_data['max_uses'])
    except services.ActionRefused as exc:
        messages.error(request, str(exc))
        return redirect(f'/restaurants/{restaurant.pk}/')
    # Shown in this answer only: the key is in no database and no session.
    link = keys.link(plain, settings.KOVO_DOMAIN)
    return render(request, 'console/key_created.html', {
        'restaurant': restaurant, 'stored': stored, 'key': plain, 'link': link, 'qr': keys.qr_svg(link),
    })


@require_POST
def key_revoke(request, pk, key_pk):
    stored = get_object_or_404(ActivationKey, pk=key_pk, restaurant_id=pk)
    services.revoke_key(stored, _operator(request))
    messages.success(request, f'Key …{stored.hint} revoked. Devices already activated keep working.')
    return redirect(f'/restaurants/{pk}/')


@require_POST
def activation_revoke(request, pk, activation_pk):
    activation = get_object_or_404(Activation, pk=activation_pk, restaurant_id=pk)
    error = services.revoke_activation(activation, _operator(request))
    if error:
        messages.error(request, f'Revoked here, but the restaurant server did not answer ({error.code}). '
                                'Revoke it again once the server is back, or from its Settings → Devices.')
    else:
        messages.success(request, f'{activation.device_name} is revoked and signed out.')
    return redirect(f'/restaurants/{pk}/')


@require_http_methods(['GET', 'POST'])
def agreement_new(request, pk):
    restaurant = _restaurant(pk)
    form = AgreementFields(request.POST or None, request.FILES or None)
    if request.method == 'POST' and form.is_valid():
        data = form.cleaned_data
        try:
            services.record_agreement(restaurant, data['agreement_version'], data['signed_by'], data['signed_on'],
                                      data['signed_copy'], _operator(request))
        except services.ValidationError as exc:
            form.add_error('signed_copy', exc)
        else:
            messages.success(request, 'Agreement recorded.')
            return redirect(f'/restaurants/{restaurant.pk}/')
    return render(request, 'console/agreement_new.html', {'form': form, 'restaurant': restaurant})


@require_safe
def agreement_document(request, pk, agreement_pk):
    agreement = get_object_or_404(Agreement, pk=agreement_pk, restaurant_id=pk)
    response = HttpResponse(bytes(agreement.document), content_type='application/pdf')
    safe_name = ''.join(ch for ch in agreement.document_name if ch.isalnum() or ch in '._-') or 'agreement.pdf'
    response['Content-Disposition'] = f'attachment; filename="{safe_name}"'
    return response


@require_safe
def event_list(request):
    events = Event.objects.select_related('restaurant')
    action = request.GET.get('action', '').strip()
    if action:
        events = events.filter(action__startswith=action)
    return render(request, 'console/events.html', {'events': events[:300], 'action': action})
