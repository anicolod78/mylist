# mylist — Lista della spesa condivisa

App Flutter per liste della spesa condivise tra più dispositivi. Il contenuto
delle liste è cifrato end-to-end: il database vede solo testo cifrato.

- **Target primario:** Android
- **Testabile in:** browser (Flutter Web)

## Funzionalità

- Più liste seguite sul dispositivo, con una preferita che si apre all'avvio.
- **Tipo lista**: `Lista spesa` raggruppa gli articoli per settore merceologico,
  `Elenco` li tiene in una lista semplice. Scelto alla creazione, modificabile
  dopo, sincronizzato insieme alla lista.
- **Classificazione che impara**: gli articoli vengono assegnati a un settore in
  automatico; ogni correzione manuale viene ricordata *solo sul dispositivo*
  (`SharedPreferences`), perché nessun nome in chiaro finisca sul server.
- **Ingest da messaggi**: un parser trasforma il testo (righe/virgole/bullet) in
  elementi. Es. `latte, pane\n2 uova\n- pomodori` → 4 elementi.
- **Spunta → conferma → elimina**: spuntando un elemento passa in "Acquistati
  (in attesa di conferma)"; il pulsante *Conferma acquisti* li elimina in via
  definitiva dopo un dialogo di conferma.
- Modifica (matita) e cancellazione singola (swipe verso sinistra).
- **Widget sulla schermata home** (Android), aggiornato anche ad app chiusa da un
  task periodico `workmanager` ogni 15 minuti.
- Font a scelta, anche un `.ttf`/`.otf` preso dal dispositivo, e dimensione del
  testo regolabile in punti.
- Funziona offline: la cache di Firestore serve i dati e le scritture partono
  quando torna la connessione.

## Come funziona la condivisione

Le liste stanno su **Cloud Firestore**. L'accesso usa un account **anonimo** di
Firebase Auth creato dall'app: nessuna registrazione, nessuna email, nessuna
rubrica.

Struttura dei dati:

```
lists/{listId}                  -> { name, type, createdAt }
lists/{listId}/items/{itemId}   -> { name, purchased, category, createdAt }
```

`{listId}` è l'identificativo di sharing: chi lo conosce può aprire la lista.

### Cifratura end-to-end

I testi sono cifrati sul dispositivo con **AES-256-GCM** (`crypto_service.dart`)
prima di essere scritti. La chiave non viene mai caricata su Firestore: vive sui
dispositivi e viaggia dentro il **codice di condivisione**, che è

```
listId#chiaveBase64url
```

e che si passa all'altra persona per messaggio. Chi ha accesso al database,
amministratore Firebase compreso, legge soltanto testo cifrato.

| Sul server | In chiaro? |
|---|---|
| Nome della lista | no, cifrato |
| Nome degli articoli | no, cifrato |
| Settore merceologico dell'articolo | no, cifrato |
| Tipo della lista (`shopping` / `plain`) | sì |
| Stato spuntato dell'articolo | sì |
| Data di creazione | sì |

### Regole di sicurezza

La cifratura protegge il contenuto, non l'accesso: a decidere chi può leggere e
scrivere sono le regole di Firestore, in `firestore.rules`. In sintesi:

- le liste non si possono elencare (chi non ha un `listId` non lo trova);
- le liste non si possono cancellare, nemmeno conoscendone il codice;
- si scrive solo nella forma che l'app usa, e la data di creazione non si
  riscrive.

Il file in questo repository è la copia versionata. Quelle che contano sono le
regole pubblicate nella console Firebase (Firestore Database → Regole): vanno
confrontate con questo file prima di pubblicarle, e provate nel Playground
della console. Casi utili da simulare:

| Operazione | Percorso | Atteso |
|---|---|---|
| `get` autenticato | `/lists/<listId>` | consentito |
| `list` autenticato | `/lists` | negato |
| `delete` autenticato | `/lists/<listId>` | negato |
| `get` non autenticato | `/lists/<listId>` | negato |
| `create` con `name`, `purchased`, `createdAt` | `/lists/<listId>/items/<id>` | consentito |
| `update` con un campo estraneo | `/lists/<listId>/items/<itemId>` | negato |

I testi cifrati hanno prefisso `v1:`, così le liste create prima della cifratura
restano leggibili (retrocompatibilità).

### Ingest da messaggi

Separato dalla condivisione delle liste: serve a riempire una lista partendo da
un messaggio ricevuto altrove.

| Direzione | Pacchetto | Android | Web |
|-----------|-----------|---------|-----|
| **In uscita** — condividi il codice della lista | `share_plus` | menu di sistema nativo | Web Share API (dove supportato) |
| **In entrata** — ricevi item da un messaggio | `receive_sharing_intent` | dalla app (WhatsApp/SMS) → "Condividi" → *mylist* | non supportato → si usa l'**incolla manuale** (stesso parser) |

> Su Android l'app compare nel menu "Condividi" grazie agli `intent-filter`
> aggiunti in `android/app/src/main/AndroidManifest.xml`.

## Struttura del codice

```
lib/
├─ main.dart                          # bootstrap Firebase, provider, task del widget
├─ firebase_options.dart              # configurazione generata (android + web)
├─ models/
│  ├─ shopping_item.dart              # articolo
│  ├─ shopping_list_meta.dart         # lista seguita (id, nome, chiave, tipo)
│  ├─ list_type.dart                  # Lista spesa / Elenco
│  └─ category.dart                   # settori merceologici
├─ services/
│  ├─ firestore_repository.dart       # accesso a Firestore
│  ├─ crypto_service.dart             # AES-256-GCM + codice di condivisione
│  ├─ followed_lists_store.dart       # liste seguite e preferita (locale)
│  ├─ category_learning.dart          # correzioni di categoria apprese (locale)
│  ├─ font_controller.dart            # font e dimensione del testo
│  ├─ home_widget_service.dart        # widget della home
│  ├─ widget_background.dart          # task periodico workmanager
│  ├─ widget_content.dart             # contenuto mostrato dal widget
│  ├─ message_parser.dart             # testo messaggio → lista di nomi
│  └─ share_service.dart              # share_plus + receive_sharing_intent
├─ state/
│  ├─ followed_lists_controller.dart  # elenco liste, creazione, aggiunta per codice
│  └─ shopping_list_provider.dart     # stato della lista aperta
├─ widgets/                           # dialog (modifica lista, codice, testo)
└─ screens/
   ├─ lists_screen.dart               # elenco delle liste
   └─ shopping_list_screen.dart       # lista aperta
```

`services/list_repository.dart` è la vecchia persistenza locale precedente a
Firestore: non è più referenziato.

## Come eseguire

Serve un progetto Firebase con Firestore e l'autenticazione anonima attiva; i
valori stanno in `lib/firebase_options.dart` (generato da FlutterFire e versionato;
non serve `google-services.json`, il plugin Google Services non è in uso).

Android (device/emulatore collegato):
```bash
flutter run -d <device-id>
```

Web (test in browser):
```bash
flutter run -d web-server --web-port 8080
```

Test unitari:
```bash
flutter test
```

## Rilascio

L'APK di release va firmato con la chiave personale: le credenziali stanno in
`android/key.properties`, che non è versionato. Senza quel file la build di
release si ferma invece di ripiegare sulla chiave di debug.

```bash
flutter build apk --release
```

La pubblicazione avviene sullo store personale (repository `appstore`), non sul
Play Store.
