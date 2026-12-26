// TapFlow wallet top-up with Razorpay (Standard Checkout), as index.html does with Cashfree:
// it opens Razorpay's checkout for an order our backend already created. The app opens this page as
//   .../tapflow/razorpay.html#order=<gw_…>&rzp=<order_…>&key=<rzp_…>&amount=<paise>&phone=…&email=…&api=<backend>
// Only the public key id is here (never the secret). After paying, the three values Razorpay gives
// (payment id, order id, signature) are sent to our backend, which checks the signature and the payment
// with Razorpay before it adds the money; then done.html, where the app closes this page and asks the
// backend for the result (it also learns it from Razorpay itself, so nothing is lost if this post fails).
(function () {
  var msg = document.getElementById('msg');
  var again = document.getElementById('again');
  var p = new URLSearchParams(location.hash.slice(1));
  var order = p.get('order') || '';
  var rzp = p.get('rzp') || '';
  var key = p.get('key') || '';
  var amount = Number(p.get('amount') || 0);
  var phone = p.get('phone') || '';
  var email = p.get('email') || '';
  var api = (p.get('api') || '').replace(/\/+$/, '');
  // Only our own backend may receive the payment's proof: a link made by
  // someone else with another address is refused.
  var API = 'https://tapflow.synoventum.us.cc';
  var hash = location.hash;
  var logo = new URL('logo.png', location.href).href;   // TapFlow's mark, in Razorpay's window
  try { history.replaceState(null, '', location.pathname); } catch (e) {}

  function say(text, retry) { msg.textContent = text; again.hidden = !retry; }
  function done() { location.replace('done.html?order_id=' + encodeURIComponent(order)); }

  if (!/^gw_[a-f0-9]{24}$/.test(order) || !/^order_[A-Za-z0-9]{6,40}$/.test(rzp) || !/^rzp_(test|live)_[A-Za-z0-9]{6,40}$/.test(key)
    || !(amount >= 100) || api !== API) {
    say('This payment link is not valid. Go back to the app and start a new top-up.', false);
    document.querySelector('.choices').hidden = true;
    return;
  }
  document.getElementById('amt').textContent = '₹' + (amount / 100).toLocaleString('en-IN', { maximumFractionDigits: 2 });

  function verify(r) {
    say('Checking the payment…', false);
    var body = JSON.stringify({ razorpay_payment_id: r.razorpay_payment_id, razorpay_order_id: r.razorpay_order_id, razorpay_signature: r.razorpay_signature });
    var finished = false;
    var go = function () { if (!finished) { finished = true; done(); } };
    setTimeout(go, 15000); // a slow network never keeps the person here
    fetch(api + '/pay/' + order + '/verify', { method: 'POST', headers: { 'content-type': 'application/json' }, body: body, mode: 'cors', credentials: 'omit' })
      .then(go, go);
  }

  function open() {
    if (typeof Razorpay !== 'function') { say('Could not open the payment page. Check your internet connection and try again.', true); return; }
    say('Opening the secure payment page…', false);
    var rz = new Razorpay({
      key: key, order_id: rzp, amount: amount, currency: 'INR',
      name: 'TapFlow', description: 'Add money to your wallet', image: logo,
      prefill: { contact: phone, email: email },
      theme: { color: '#E11D48', backdrop_color: '#1C0A0E' },
      // Inside the app (Android WebView): Razorpay lists the phone's UPI apps (Google Pay, PhonePe,
      // Paytm...) only with this; the app opens the one picked (PayActivity: upi:// / intent://).
      webview_intent: true,
      // Only UPI inside Razorpay's window: the UPI QR and the phone's UPI apps; no
      // cards, EMI, net banking, wallets or pay later.
      config: {
        display: {
          blocks: { upi: { name: 'Pay with UPI', instruments: [{ method: 'upi', flows: ['qr', 'intent'] }] } },
          sequence: ['block.upi'],
          hide: [{ method: 'card' }, { method: 'emi' }, { method: 'cardless_emi' }, { method: 'paylater' }, { method: 'netbanking' }, { method: 'wallet' }],
          preferences: { show_default_blocks: false }
        }
      },
      handler: verify,
      modal: { ondismiss: function () { say('Payment cancelled. No money was taken.', true); } }
    });
    rz.on('payment.failed', function (e) {
      var why = e && e.error && e.error.description ? e.error.description : '';
      say('Payment failed' + (why ? ': ' + why : '') + '. You can try again.', true);
    });
    rz.open();
  }
  again.addEventListener('click', open);
  // Scan QR code: Razorpay's own UPI QR page for this same order (razorpay-qr.html).
  document.getElementById('payapp').addEventListener('click', open);
  document.getElementById('payqr').addEventListener('click', function () { location.href = 'razorpay-qr.html' + hash; });
  say('Choose how to pay:', false);
})();
