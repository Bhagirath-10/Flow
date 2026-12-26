// The app's update page: the app's "Download" opens
//   .../tapflow/download.html#apk=<https link of the APK>&name=<version>&app=<app name>
// and the person taps a real Download button here (a direct APK link opened from the app downloaded
// silently and looked like nothing happened). Only https links to an APK (or a GitHub release file).
(function () {
  var p = new URLSearchParams(location.hash.slice(1));
  var apk = p.get('apk') || '';
  var name = (p.get('name') || '').replace(/[^0-9A-Za-z._-]/g, '').slice(0, 40);
  var app = (p.get('app') || 'the app').replace(/[^0-9A-Za-z ._-]/g, '').slice(0, 40);
  var ok = /^https:\/\/[^\s@\\/?#]+\/\S+$/i.test(apk) && apk.length <= 500 &&
    (/\.apk([?#].*)?$/i.test(apk) || /^https:\/\/github\.com\/[^/]+\/[^/]+\/releases\/download\/\S+$/i.test(apk));
  if (!ok) { document.getElementById('msg').textContent = 'This download link is not valid. Open the app again and tap Download.'; return; }
  document.getElementById('title').textContent = 'Update ' + app;
  document.getElementById('sub').textContent = 'Version ' + (name || 'new') + ' is ready. Install it over the app you have.';
  var a = document.getElementById('get');
  a.href = apk; a.hidden = false; a.textContent = 'Download ' + app + (name ? ' ' + name : '');
  a.setAttribute('rel', 'noopener');
  document.getElementById('steps').hidden = false;
})();
