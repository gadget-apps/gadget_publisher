# Gadget Publisher

Flutter Web — fila interna **gerar → aprovar → publicar** (Facebook Página + Instagram) para Angel's Care, Gadget Apps e DiáriaSegura.

- Firebase: `gadgetapps-portal` (Auth BKF / Firestore / Storage)
- Código: `C:\GadgetApps\Publisher_web`
- Docs: `G:\Meu Drive\GadgetApps\Publisher_web\Documentações`

## Rodar local

```bash
cd C:\GadgetApps\Publisher_web
flutter pub get
flutter run -d chrome
```

Login: conta Firebase Auth que exista em `bkf_operators` com `active != false`.

## O que esta build faz

| Fluxo | Estado |
|---|---|
| Login allowlist BKF | OK |
| Solicitar post (IA stub) | OK — Gemini+ImagineArt via CF depois |
| Upload + legenda sugerida | OK (Storage) |
| Fila / filtros | OK |
| Aprovar agora \| agendar | OK (Meta Graph API: marcação local MVP) |
| Reprovar / melhoria (teto 5) | OK |
| Publicação real Meta | Pendente (Cloud Function) |
| Scheduler tick | Pendente |

## Regras Firestore

Trecho `social_posts` foi adicionado em `GadgetApps_portal/firestore.rules`. Deploy:

```bash
cd C:\GadgetApps\GadgetApps_portal
firebase deploy --only firestore:rules
```

## Hosting (opcional)

Criar site `gadget-publisher` no projeto e:

```bash
flutter build web --release
firebase deploy --only hosting:publisher
```

## Storage

Pasta `social_posts/{uid}/…`. Ajuste Storage Rules no console para operadores autenticados escreverem nesse prefixo.
