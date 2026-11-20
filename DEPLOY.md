# Deploy della web app (repo privato)

Il repository è **privato**, quindi GitHub Pages (piano gratuito) non può
pubblicarlo: il vecchio workflow è stato rimosso. La web app si pubblica su un
hosting statico gratuito tramite **drag-drop**, senza CLI.

## Build

```bash
flutter build web --release
```

Produce la cartella `build/web` (già pronta, con il file `_redirects` per il
routing SPA). La base-href resta `/` (hosting alla radice del dominio).

## Pubblicazione (scegline uno)

### Netlify Drop (più semplice)
1. Vai su https://app.netlify.com/drop
2. Trascina la **cartella `build/web`** (o lo zip) nell'area di rilascio.
3. Ottieni subito un URL `https://<nome>.netlify.app/`.
4. Per aggiornare: ri-esegui il build e ri-trascina (o, se "claimi" il sito,
   puoi ricaricare la stessa destinazione).

### Cloudflare Pages
1. Dashboard Cloudflare → **Workers & Pages** → **Create** → **Pages** →
   **Upload assets**.
2. Carica `build/web`. Ottieni un URL `https://<progetto>.pages.dev/`.

## Note
- `_redirects` (`/* /index.html 200`) gestisce il routing come SPA ed è
  riconosciuto sia da Netlify sia da Cloudflare Pages.
- **Firebase**: l'accesso anonimo funziona da qualsiasi dominio (i "domini
  autorizzati" servono solo ai login OAuth). Se in futuro aggiungi un login
  Google/OAuth, aggiungi il dominio dell'hosting in Firebase → Authentication →
  Settings → Domini autorizzati.
- `receive_sharing_intent`, widget home e aggiornamento in background sono
  funzioni native Android: sul web sono disattivate in modo sicuro.
- Per un deploy automatico da repo privato servirebbe collegare Netlify/
  Cloudflare al repository (con build di Flutter personalizzata): più complesso,
  non necessario per l'uso attuale.
