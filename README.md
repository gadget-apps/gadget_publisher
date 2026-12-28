# Gadget Publisher

Flutter Web — fila interna **gerar → aprovar → publicar** (Facebook Página + Instagram) para Angel's Care, Gadget Apps e DiáriaSegura.

- Firebase: `gadgetapps-portal` (Auth BKF / Firestore / Storage)
- Código: `C:\GadgetApps\Publisher_web`
- Docs: `G:\Meu Drive\GadgetApps\Publisher_web\Documentações`
- Site (GitHub Pages): https://gadget-apps.github.io/gadget_publisher/

## Branches

| Branch | Papel |
|---|---|
| `sand-box` | Desenvolvimento ativo (default de trabalho) |
| `app-hml` | Homologação — build de teste estável |
| `app-prd` | Produção — dispara o deploy do GitHub Pages |

Fluxo: trabalhar em `sand-box` → promover para `app-hml` → promover para `app-prd` (publica).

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
| Aprovar agora \| agendar | OK (enfileira worker; não marca publicado no cliente) |
| Reprovar / melhoria (teto 5) | OK |
| Publicação Meta | Worker `tickPublisherPublish` (5 min) + dryRun / Graph |
| Scheduler tick | OK (`tickPublisherPublish`) |

### Config Meta (`publisher_config/meta` no Firestore)

```json
{
  "dryRun": true,
  "graphVersion": "v21.0",
  "brands": {
    "angels_care": {
      "pageId": "",
      "pageAccessToken": "",
      "igUserId": ""
    }
  }
}
```

Com `dryRun: true` (padrão se o doc não existir), o worker marca **publicado** com nota de simulação e **não** chama a Graph. Para Graph real: preencha tokens/IDs e `dryRun: false` (app Meta em Development + página/IG de teste).

**BKF (hub `/intranet/bkf/`):** atalho “Abrir Publisher” → telas do app (`http://localhost:5180`). Tick/retry de Meta ficam no Publisher / Cloud Functions, não no hub.

## Regras Firestore

Trecho `social_posts` foi adicionado em `GadgetApps_portal/firestore.rules`. Deploy:

```bash
cd C:\GadgetApps\GadgetApps_portal
firebase deploy --only firestore:rules
```

## Hosting (GitHub Pages)

Mesma estratégia do `alimentacao-cardapios`: site em `github.io`.

- URL: https://gadget-apps.github.io/gadget_publisher/
- Fonte: branch `app-prd` + workflow `.github/workflows/deploy-pages.yml`
- Build: `flutter build web --release --base-href /gadget_publisher/`
- Deep links (`/post/:id`, `/fila`…): o workflow copia `index.html` → `404.html` (SPA no GitHub Pages)

Push em `app-prd` (ou *Actions → Deploy GitHub Pages → Run workflow*) publica.

No Firebase Console → Authentication → Authorized domains, inclua `gadget-apps.github.io`
se a auth anônima falhar no domínio publicado.

### Alternativa Firebase Hosting

```bash
flutter build web --release
firebase deploy --only hosting:publisher
```

## Storage

Pasta `social_posts/{uid}/…`. Ajuste Storage Rules no console para operadores autenticados escreverem nesse prefixo.

## Repostagem por plataforma

Em **Fila / histórico**, nos detalhes de um post ou em **Novo post → Repostagem**,
abra a repostagem por plataforma. Cada plataforma tem o botão **Repostar agora**.
Após a confirmação, o Publisher cria um novo post somente para as plataformas
escolhidas e aciona o worker de publicação. O post original é preservado.

Também é possível marcar várias plataformas ou criar uma cópia para revisão.
Neste Publisher, o LinkedIn aceita imagens e o YouTube exige vídeo.
