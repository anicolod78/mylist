# Deploy della web app su GitHub Pages

La web app Flutter è pubblicabile gratuitamente su **GitHub Pages** tramite la
GitHub Action in `.github/workflows/deploy.yml` (build + deploy automatici a
ogni push su `main`).

## Passi (una volta sola)

1. **Crea un repository PUBBLICO** sul tuo GitHub (Pages è gratis sui repo
   pubblici; sui privati serve un piano a pagamento). Nome a piacere, es.
   `mylist`.

2. **Collega e pubblica** il codice (dalla cartella del progetto):
   ```bash
   git init
   git add .
   git commit -m "mylist: lista della spesa condivisa"
   git branch -M main
   git remote add origin https://github.com/<tuo-utente>/<nome-repo>.git
   git push -u origin main
   ```

3. **Abilita Pages via Actions**: su GitHub → **Settings → Pages → Build and
   deployment → Source = GitHub Actions**. Il workflow parte da solo (o
   lancialo da **Actions → Deploy web to GitHub Pages → Run workflow**).

4. **Autorizza il dominio su Firebase** (necessario per il login anonimo):
   Firebase Console → **Authentication → Settings → Domini autorizzati** →
   aggiungi `\<tuo-utente\>.github.io`.

Fatto: il sito sarà su `https://<tuo-utente>.github.io/<nome-repo>/`.

## Note

- La `base-href` viene impostata automaticamente dal nome del repository. Se usi
  un repo "user site" (`<utente>.github.io`), la base-href va messa a `/`
  invece che `/<nome-repo>/` — chiedi e adatto il workflow.
- `firebase_options.dart` è committato: contiene solo **chiavi client pubbliche**
  (le API key Firebase sono pensate per stare nel client). La sicurezza è data
  dalle **regole Firestore** + **domini autorizzati**, non dalla segretezza
  della chiave.
- Le **chiavi di cifratura** delle liste NON sono nel repo: stanno nel
  `localStorage` del browser di ciascun utente. Cancellando i dati del sito si
  perde la chiave locale → per riaprire una lista cifrata serve di nuovo il suo
  *codice di condivisione*.
- `receive_sharing_intent` non funziona su web: sul sito si usa l'incolla
  manuale del messaggio (stesso parser). Su Android funziona nativamente.
