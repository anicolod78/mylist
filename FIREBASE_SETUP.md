# Setup Firebase (sincronizzazione condivisa)

La condivisione in tempo reale tra dispositivi usa **Cloud Firestore** +
**Authentication anonima**. Serve un progetto Firebase creato col tuo account
Google (questo passaggio non è automatizzabile da me).

## 1. Crea il progetto
1. Vai su https://console.firebase.google.com → **Aggiungi progetto**.
2. Nome a piacere (es. `mylist`). Google Analytics non necessario.

## 2. Attiva i servizi
- **Firestore Database** → *Crea database* → modalità *Production* (le regole le
  impostiamo al punto 4) → scegli una region (es. `europe-west`).
- **Authentication** → *Get started* → scheda **Sign-in method** → abilita
  **Anonimo**.

## 3. Collega l'app Flutter
Dalla cartella del progetto (`D:\ITN\LOCAL\FLUTTER\mylist`):

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

- Fai login col tuo account Google quando richiesto.
- Seleziona il progetto Firebase creato.
- Seleziona le piattaforme: **android** (e **web** se vuoi testarlo in browser).

Questo genera/sovrascrive `lib/firebase_options.dart` con la configurazione
reale. **Non serve** aggiungere `google-services.json` a mano: usiamo la
configurazione "dart-only".

## 4. Regole di sicurezza Firestore
In console → Firestore → **Regole**, incolla:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /lists/{listId} {
      // 'get' (accesso per ID) ma NON 'list' → nessuno può enumerare le liste
      allow get, write: if request.auth != null;

      match /items/{itemId} {
        allow read, write: if request.auth != null;
      }
    }
  }
}
```

Significato: può leggere/scrivere solo un dispositivo autenticato (anche in
forma anonima) che **conosce l'ID della lista** (l'ID lungo e casuale fa da
chiave d'accesso). Usando `get` invece di `read` sulla collezione `lists`,
nessuno può **elencare** tutte le liste: senza conoscerne l'ID non trova nulla.
Ulteriore rafforzamento possibile: una lista membri (uid) per ogni lista.

## 5. Ricompila
```bash
flutter run                  # su device/emulatore
# oppure
flutter build apk --release  # APK di test
```

Se tutto è a posto, all'avvio vedrai la schermata **"Le mie liste"** invece di
"Configura Firebase".

## Come si usa
- **Nuova lista** → crea la lista e mostra l'**ID di sharing** (copia/condividi).
- Sul **secondo dispositivo** → *Aggiungi con ID* → incolla l'ID.
- Le modifiche su un dispositivo compaiono sull'altro in tempo reale.
