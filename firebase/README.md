# PDFAM Firebase source (project pdfam-e9erit)

`functions/` and `hosting/` are copied here by the export script on every release.

## Cloud Functions

    cd firebase
    firebase deploy --only functions

To deploy a few functions only: `firebase deploy --only functions:name1,functions:name2`.

Secrets are **not** in git. Create `functions/.env` with the Stripe keys, the Stripe
webhook secret, `LEGACY_PLUS_PRICE_ID`, `STREAM_API_KEY` and `STREAM_API_SECRET`
before deploying.

## Hosting

    cd firebase/hosting
    firebase deploy --only hosting

`public/download/` (app package and demo video) is kept out of git. A hosting deploy
from a fresh clone would remove those downloads from the site, so copy them in first.

## Security rules

Rules are published in the Firebase console and mirrored here. Do not deploy them
from this folder.

**Check before relying on `firestore.rules` and `storage.rules`:** the copies here came
from the FlutterFlow export and do not match the live Storage behaviour. Paste the
published rules from the console over them; do not publish these files.
