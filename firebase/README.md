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

`firestore.rules` and `storage.rules` are synced copies of the **live** published rules.

- Rules are published only from the Firebase console.
- Never use FlutterFlow's "Deploy rules" button: it would replace the live rules with
  FlutterFlow's generated ones.
- Do not deploy rules from this folder. After changing rules in the console, copy them here.

The export script restores these two files after every FlutterFlow export, so an export
never overwrites them.
