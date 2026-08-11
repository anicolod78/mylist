# mylist — Lista della spesa condivisa

App Flutter per gestire una lista della spesa, alimentabile tramite messaggi
(SMS/WhatsApp) e con flusso di conferma sugli acquisti.

- **Target primario:** Android
- **Testabile in:** browser (Flutter Web)

## Funzionalità

- Aggiunta rapida di elementi dal campo in basso.
- **Ingest da messaggi**: un parser trasforma il testo (righe/virgole/bullet) in
  elementi. Es. `latte, pane\n2 uova\n- pomodori` → 4 elementi.
- **Spunta → conferma → elimina**: spuntando un elemento passa in "Acquistati
  (in attesa di conferma)"; il pulsante *Conferma acquisti* li elimina in via
  definitiva dopo un dialogo di conferma.
- Modifica (matita) e cancellazione singola (swipe verso sinistra).
- Persistenza locale automatica (`shared_preferences`, funziona anche su web).

## Condivisione tra utenti (come funziona)

Non c'è un backend cloud: la condivisione avviene **socialmente** tramite i
messaggi, usando le API native del sistema.

| Direzione | Pacchetto | Android | Web |
|-----------|-----------|---------|-----|
| **In uscita** — condividi la lista | `share_plus` | menu di sistema nativo | Web Share API (dove supportato) |
| **In entrata** — ricevi item da un messaggio | `receive_sharing_intent` | dalla app (WhatsApp/SMS) → "Condividi" → *mylist* | non supportato → si usa l'**incolla manuale** (stesso parser) |

> Su Android l'app compare nel menu "Condividi" grazie agli `intent-filter`
> aggiunti in `android/app/src/main/AndroidManifest.xml`.

## Struttura del codice

```
lib/
├─ main.dart                     # bootstrap, provider, ascolto share in entrata
├─ models/shopping_item.dart     # modello + (de)serializzazione JSON
├─ services/
│  ├─ list_repository.dart       # persistenza locale (punto di innesto backend)
│  ├─ message_parser.dart        # testo messaggio → lista di nomi
│  └─ share_service.dart         # share_plus + receive_sharing_intent (guardati per web)
├─ state/shopping_list_provider.dart  # stato + logica (ChangeNotifier)
└─ screens/shopping_list_screen.dart  # UI
```

## Come eseguire

Web (test in browser):
```bash
flutter run -d web-server --web-port 8080
```

Android (device/emulatore collegato):
```bash
flutter run -d <device-id>
```

Test unitari:
```bash
flutter test
```

## Roadmap — Fase 2 (opzionale)

- **Sync tra dispositivi in tempo reale**: sostituire/estendere
  `ListRepository` con Firebase Firestore o API REST, mantenendo la stessa
  interfaccia (`load` / `save`).
- **Ricezione automatica SMS/WhatsApp**: richiede un backend con webhook
  (Twilio per SMS, WhatsApp Cloud API) — non è fattibile solo lato client.
