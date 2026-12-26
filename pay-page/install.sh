#!/usr/bin/env bash
# TapFlow payment page, on the server that serves the payment website:
#   1. puts the page's files in <website folder>/tapflow (an older copy is saved first, outside the website);
#   2. makes this server able to find the website's name (its DNS), when it cannot;
#   3. opens the page the way the TapFlow server does before it saves a payment account, and says the result.
# Safe to run again: what is done already is said and left as it is.
#
#   bash <(curl -fsSL <this file's address>) [website folder] [website host]
#   website folder: where the payment website's files are (found by itself when not given)
#   website host:   pay.mechodal.shop when not given
set -u

REF="fe26bb224c28a939e5c4fce6b0add219ded12491"
SRC="${PAY_SRC:-https://raw.githubusercontent.com/Bhagirath-10/Flow/$REF/pay-page/tapflow}"
ROOT="${1:-}"
HOST="${2:-pay.mechodal.shop}"
FOLDER="tapflow"
BACKEND="https://tapflow.synoventum.us.cc"
DNS_FILE="${PAY_DNS_FILE:-/etc/systemd/resolved.conf.d/90-tapflow-public-dns.conf}"
DEFAULT_ROOT="/4Born-Server/Server/Mechodal-Technology/pay"

# name sha256
FILES="
done.html 4be98effc031de3cb3d6742f52f6069d7de52b61ff2e294d8096aae856d27323
download.html a16eeb96f3a8f03545f1e3b89f62ffbcbd1f8da75fdc122e11faf05b4ef0510e
download.js e015c2dcd27b3f7f5135ac218c2a69ff3d64cc8457a36489b9be68adacaf1960
index.html 0db06deb01cdf4bc378754d1e270b1c9188135a8cd9e94576298e207d57d9d38
logo.png 2197629e3816b77c32dd75faca05b40cac7fd8c9db1bdcf70c2feba7949a0a8c
logo.svg bffd7617a56557564ebc062ce0e6ce94b41a9f3f429944d8fbd17331c0f0d03c
pay.js 27dd5ff56d18aefe7252cd9c771235090b5255c242116834d88a8cff5de0552c
razorpay-qr.html 98fc5c6f9af7f3bc11d8bae777d8bac08dd9bb1dcddc31f7832af85a8adfd220
razorpay-qr.js ea94eb16ffba05b2736481659b7bfd34758e1a5d88060128eeae16b82f2ca27e
razorpay.html 3289912fbaeab48b038ee3c233bc673d0036c5f1f4ef29d87b68f29102390ab7
razorpay.js 2a0cec8638041ebe0c5d48819d9fc734a28013e4f939a30ac5bb284f625c7dcb
style.css 3413eb905f99438bed6baacf30c5eef17c61c7d2adb05d59d6e638b1f51a7153
"

say() { printf '%s\n' "$*"; }
die() { say ""; say "STOPPED: $*"; say "Nothing else was changed."; exit 1; }

echo "$HOST" | grep -Eq '^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$' || die "\"$HOST\" is not a website host name"
for t in curl sha256sum getent; do command -v "$t" >/dev/null 2>&1 || die "this server has no \"$t\" command"; done

# ---- 1. the website's folder ----
say "== 1. The payment website's folder"
if [ -z "$ROOT" ]; then
  if [ -d "${PAY_DEFAULT_ROOT:-$DEFAULT_ROOT}" ]; then ROOT="${PAY_DEFAULT_ROOT:-$DEFAULT_ROOT}"
  else
    # Where a payment page is already: its folder's parent is the website's folder.
    FOUND="$(timeout 20 find /4Born-Server /var/www /srv /home -maxdepth 7 -type f -name razorpay.html 2>/dev/null | head -1)"
    [ -n "$FOUND" ] && ROOT="$(dirname "$(dirname "$FOUND")")"
  fi
fi
[ -n "$ROOT" ] || die "the payment website's folder was not found. Run the command again with the folder after it, for example:  ... /path/to/pay"
[ -d "$ROOT" ] || die "$ROOT is not a folder"
ROOT="${ROOT%/}"
DEST="$ROOT/$FOLDER"
say "   $ROOT"

# ---- 2. the page's files ----
say "== 2. The TapFlow page's files"
TMP="$(mktemp -d)" || die "no temporary folder could be made"
trap 'rm -rf "$TMP"' EXIT
echo "$FILES" | while read -r name sum; do
  [ -n "$name" ] || continue
  curl -fsSL --retry 3 --retry-delay 2 -o "$TMP/$name" "$SRC/$name" || { echo "$name" > "$TMP/.failed"; break; }
  got="$(sha256sum "$TMP/$name" | cut -d' ' -f1)"
  [ "$got" = "$sum" ] || { echo "$name (not the file expected)" > "$TMP/.failed"; break; }
done
[ -f "$TMP/.failed" ] && die "could not download $(cat "$TMP/.failed"). Check this server's internet and run the command again."

same=1
echo "$FILES" | while read -r name sum; do
  [ -n "$name" ] || continue
  cmp -s "$TMP/$name" "$DEST/$name" 2>/dev/null || { : > "$TMP/.differs"; break; }
done
[ -f "$TMP/.differs" ] && same=0

if [ "$same" = 1 ]; then
  say "   already there and up to date: $DEST"
else
  SUDO=""
  if [ -d "$DEST" ]; then [ -w "$DEST" ] || SUDO="sudo"; else [ -w "$ROOT" ] || SUDO="sudo"; fi
  [ -n "$SUDO" ] && say "   (this folder needs administrator rights: your password may be asked)"
  if [ -d "$DEST" ]; then
    BACKUP="$HOME/tapflow-pay-page-before-$(date +%Y%m%d-%H%M%S)"
    cp -a "$DEST" "$BACKUP" 2>/dev/null || $SUDO cp -a "$DEST" "$BACKUP" || die "the copy of the older $DEST could not be saved"
    say "   the older $DEST is saved in $BACKUP"
  fi
  $SUDO mkdir -p "$DEST" || die "$DEST could not be made"
  echo "$FILES" | while read -r name sum; do
    [ -n "$name" ] || continue
    $SUDO install -m 644 "$TMP/$name" "$DEST/$name" || { : > "$TMP/.copyfailed"; break; }
  done
  [ -f "$TMP/.copyfailed" ] && die "the files could not be written to $DEST"
  $SUDO chmod 755 "$DEST"
  # Owned as the website's folder is (only an administrator can give files away).
  [ -n "$SUDO" ] && $SUDO chown -R --reference="$ROOT" "$DEST" 2>/dev/null
  say "   written: $DEST ($(echo "$FILES" | grep -c .) files)"
fi

# ---- 3. this server finds the website's name ----
say "== 3. This server's DNS for $HOST"
resolves() { getent ahosts "$HOST" >/dev/null 2>&1; }
if resolves; then
  say "   found: $(getent ahosts "$HOST" | awk '{print $1}' | sort -u | head -2 | tr '\n' ' ')"
elif command -v resolvectl >/dev/null 2>&1 && systemctl is-active --quiet systemd-resolved 2>/dev/null; then
  say "   not found by this server's DNS (your password may be asked)"
  sudo resolvectl flush-caches 2>/dev/null; sleep 1
  if resolves; then say "   found after its DNS memory was cleared"
  else
    # Public DNS servers beside the ones the network gives: the first that knows a name answers.
    sudo mkdir -p "$(dirname "$DNS_FILE")" && printf '%s\n' '# Written by the TapFlow payment page install: public DNS servers beside the network'"'"'s own.' '# Delete this file and run "sudo systemctl restart systemd-resolved" to undo.' '[Resolve]' 'DNS=1.1.1.1 8.8.8.8' | sudo tee "$DNS_FILE" >/dev/null \
      || die "the DNS setting could not be written ($DNS_FILE)"
    sudo systemctl restart systemd-resolved; sleep 3
    if resolves; then say "   found now: public DNS servers (1.1.1.1, 8.8.8.8) added in $DNS_FILE"
    else
      printf '%s\n' '# Written by the TapFlow payment page install: public DNS servers for every name.' '# Delete this file and run "sudo systemctl restart systemd-resolved" to undo.' '[Resolve]' 'DNS=1.1.1.1 8.8.8.8' 'Domains=~.' | sudo tee "$DNS_FILE" >/dev/null
      sudo systemctl restart systemd-resolved; sleep 3
      if resolves; then say "   found now: every name is asked of the public DNS servers (1.1.1.1, 8.8.8.8), set in $DNS_FILE"
      else say "   STILL NOT FOUND. Does $HOST have a DNS record? (the setting stays in $DNS_FILE; delete it to undo)"; fi
    fi
  fi
else
  say "   not found, and this server does not use systemd-resolved: its DNS was not changed."
  say "   Set its DNS servers to 1.1.1.1 and 8.8.8.8 (in /etc/resolv.conf or the network's settings)."
fi

# ---- 4. the check the TapFlow server makes before it saves a payment account ----
URL="${PAY_CHECK_URL:-https://$HOST/$FOLDER/razorpay.html}"
say "== 4. Opening $URL"
OK=0
if command -v node >/dev/null 2>&1; then
  OUT="$(PAY_URL="$URL" node -e "
    fetch(process.env.PAY_URL, { headers: { accept: 'text/html' }, signal: AbortSignal.timeout(15000) })
      .then(async (r) => { const t = await r.text(); console.log([r.status, String(r.headers.get('content-type')).split(';')[0], t.includes('<b>TapFlow</b>') ? 'tapflow' : 'other', t.includes('$BACKEND') ? 'backend' : 'nobackend'].join(' ')); })
      .catch((e) => console.log('FAILED ' + ((e.cause && (e.cause.code || e.cause.message)) || e.name)));
  " 2>&1)"
else
  CODE="$(curl -sS -m 15 -o "$TMP/.page" -w '%{http_code} %{content_type}' "$URL" 2>/dev/null)" || CODE="FAILED curl"
  OUT="${CODE%%;*} $(grep -q '<b>TapFlow</b>' "$TMP/.page" 2>/dev/null && echo tapflow || echo other) $(grep -q "$BACKEND" "$TMP/.page" 2>/dev/null && echo backend || echo nobackend)"
fi
case "$OUT" in
  "200 text/html tapflow backend") OK=1; say "   opened: HTTP 200, the TapFlow page" ;;
  "200 text/html "*) say "   opened, but it is not the page just written: $HOST does not serve $ROOT. Run the command again with the right website folder after it." ;;
  FAILED*) say "   NOT opened: ${OUT#FAILED }" ;;
  404*) say "   HTTP 404: $HOST does not serve the folder $ROOT. Run the command again with the right website folder after it." ;;
  *) say "   answered: $OUT" ;;
esac

# The backend the page sends the payment's proof to must be this server's own address (a link with another is refused).
ENVF="$(timeout 15 find /4Born-Server /home /srv /opt -maxdepth 9 -type f -name .env -path '*TapFlow/apps/backend/shared/.env' 2>/dev/null | head -1)"
if [ -n "$ENVF" ]; then
  BASE="$(grep -E '^[[:space:]]*PUBLIC_BASE_URL=' "$ENVF" 2>/dev/null | tail -1 | cut -d= -f2- | tr -d "\"' " | sed 's#/*$##')"
  if [ -n "$BASE" ] && [ "$BASE" != "$BACKEND" ]; then
    OK=0
    say ""
    say "   WARNING: the TapFlow server's own address is set to $BASE (PUBLIC_BASE_URL), but this page"
    say "   accepts payment links of $BACKEND only. Do not use the page before this is put right."
  fi
fi

say ""
if [ "$OK" = 1 ]; then
  say "DONE. In the admin panel, give the payment account this address and press CHECK AND ADD:"
  say "   https://$HOST/$FOLDER"
else
  say "NOT DONE YET: see the lines above. The page's files are in $DEST."
  exit 2
fi
