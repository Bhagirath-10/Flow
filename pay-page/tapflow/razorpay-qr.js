// TapFlow wallet top-up: pay by scanning a UPI QR, on Razorpay's own page (Razorpay Custom
// Checkout, UPI QR "redirect flow", available to every Razorpay account). The order is the
// one our backend made (same values as razorpay.html, after #). Razorpay shows the QR for this order;
// once it is paid, Razorpay posts the result to our backend (<api>/pay/<order>/callback), which checks
// Razorpay's signature and the payment with Razorpay before it adds the money, then shows /pay/return
// (the app closes its payment screen there). The webhook and the app's status check credit it too.
(function () {
  var msg = document.getElementById('msg');
  var show = document.getElementById('show');
  var back = document.getElementById('back');
  var hash = location.hash;
  var p = new URLSearchParams(hash.slice(1));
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

  function say(text) { msg.textContent = text; }
  if (!/^gw_[a-f0-9]{24}$/.test(order) || !/^order_[A-Za-z0-9]{6,40}$/.test(rzp) || !/^rzp_(test|live)_[A-Za-z0-9]{6,40}$/.test(key)
    || !(amount >= 100) || api !== API) {
    say('This payment link is not valid. Go back to the app and start a new top-up.');
    return;
  }
  document.getElementById('amt').textContent = '₹' + (amount / 100).toLocaleString('en-IN', { maximumFractionDigits: 2 });
  back.hidden = false;
  back.addEventListener('click', function () { location.replace('razorpay.html' + hash); });

  function go() {
    if (typeof Razorpay !== 'function') { say('Could not open Razorpay. Check your internet connection and try again.'); show.hidden = false; return; }
    say('Opening Razorpay\'s QR code…');
    show.hidden = true;
    try {
      var rz = new Razorpay({ key: key, redirect: true, image: new URL('logo.png', location.href).href });
      rz.on('payment.error', function (e) {
        var why = e && e.error && e.error.description ? e.error.description : '';
        say('The QR code could not be opened' + (why ? ': ' + why : '') + '. Try again, or pay with a UPI app.');
        show.hidden = false;
      });
      rz.createPayment({
        amount: amount, currency: 'INR', order_id: rzp, email: email, contact: phone,
        method: 'upi', upi: { qr: true, timeout: 10 },
        callback_url: api + '/pay/' + order + '/callback'
      });
    } catch (err) {
      say('The QR code could not be opened. Try again, or pay with a UPI app.');
      show.hidden = false;
    }
  }
  show.addEventListener('click', go);
  go();
})();
