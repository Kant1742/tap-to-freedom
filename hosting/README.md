# Firebase Hosting

Kant Studio's web pages, served by Firebase Hosting. For now that is the
privacy policy of Tap to Freedom, at `/tap-to-freedom/privacy`.

The page is built from `docs/privacy-policy.md` by `tool/policy_html.py`
and deployed by the workflow `.github/workflows/firebase.yml` whenever the
policy changes on `main` (or by hand: Actions > Firebase Hosting > Run
workflow). The `public` folder is created during the deploy; it is not
kept in git.

The workflow needs, in the repository's Settings > Secrets and variables >
Actions:

- variable `FIREBASE_PROJECT_ID`: the Firebase project's ID
- secret `FIREBASE_SERVICE_ACCOUNT`: the JSON key of a service account with
  the roles Firebase Hosting Admin, API Keys Viewer and Service Usage
  Consumer (the deploy action's
  [setup guide](https://github.com/FirebaseExtended/action-hosting-deploy/blob/main/docs/service-account.md))
