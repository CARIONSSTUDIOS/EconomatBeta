// The web activation page: sends the key, then opens the restaurant's own
// address. A key in the link (after #) never reaches any server: it's taken
// from the address bar, which is then cleared.
(function () {
  'use strict';
  var lang = (navigator.language || 'fr').slice(0, 2) === 'en' ? 'en' : 'fr';
  var texts = {
    fr: {
      typo: 'Vérifiez la clé : un caractère est mal tapé.',
      invalid: "Cette clé n'est pas valide. Demandez-en une nouvelle à votre responsable.",
      throttled: "Trop d'essais. Réessayez dans quelques minutes.",
      network: 'Pas de connexion. Réessayez.'
    },
    en: {
      typo: 'Check the key: a character is mistyped.',
      invalid: 'This key is not valid. Ask your manager for a new one.',
      throttled: 'Too many tries. Try again in a few minutes.',
      network: 'No connection. Try again.'
    }
  }[lang];

  document.documentElement.lang = lang;
  Array.prototype.forEach.call(document.querySelectorAll('[data-' + lang + ']'), function (el) {
    el.textContent = el.getAttribute('data-' + lang);
  });

  var form = document.getElementById('activate');
  var input = document.getElementById('key');
  var message = document.getElementById('message');
  var button = form.querySelector('button');

  if (location.hash.length > 1) {
    var fromLink = location.hash.slice(1);
    try {
      fromLink = decodeURIComponent(fromLink);
    } catch (e) {
      // A mangled link (a stray "%"): shown as it is, to be corrected by hand.
    }
    input.value = fromLink;
    history.replaceState(null, '', location.pathname);
  }

  form.addEventListener('submit', function (event) {
    event.preventDefault();
    message.textContent = '';
    button.disabled = true;
    fetch('/api/activate/', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ key: input.value, kind: 'web' }),
      credentials: 'omit',
      cache: 'no-store'
    }).then(function (response) {
      return response.json().then(function (data) {
        return { ok: response.ok, data: data || {} };
      });
    }).then(function (result) {
      var url = result.ok && result.data.restaurant ? result.data.restaurant.url : '';
      if (/^https:\/\/[a-z0-9.-]+\/?$/.test(url)) {
        location.assign(url);
        return;
      }
      var code = result.data.code;
      message.textContent = code === 'key_typo' ? texts.typo : code === 'throttled' ? texts.throttled : texts.invalid;
      button.disabled = false;
    }).catch(function () {
      message.textContent = texts.network;
      button.disabled = false;
    });
  });
})();