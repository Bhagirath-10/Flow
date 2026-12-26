// TapFlow wallet top-up: opens Cashfree's checkout for an order our
// backend already created. The app opens this page as
//   .../tapflow/#session=<payment_session_id>&order=<order_id>&env=<sandbox|production>
// No keys here and no calls to our backend: the backend made the order and
// learns the result from Cashfree itself; the app then asks the backend.
(function () {
  var msg = document.getElementById('msg');
  var p = new URLSearchParams(location.hash.slice(1));
  var session = p.get('session') || '';
  var order = p.get('order') || '';
  var env = p.get('env') === 'production' ? 'production' : 'sandbox';
  // Drop the session from the address bar and history once read.
  try { history.replaceState(null, '', location.pathname); } catch (e) {}
  if (!/^[A-Za-z0-9_.=-]{10,400}$/.test(session) || !/^gw_[a-f0-9]{24}$/.test(order)) {
    msg.textContent = 'This payment link is not valid. Go back to the app and start a new top-up.';
    return;
  }
  try {
    Cashfree({ mode: env }).checkout({ paymentSessionId: session, redirectTarget: '_self' });
  } catch (e) {
    msg.textContent = 'Could not open the payment page. Check your internet connection and try again.';
  }
})();
