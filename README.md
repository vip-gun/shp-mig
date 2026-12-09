# SharePoint 2013 → SharePoint Server SE migration

Guidelines, inventory exercises, test scripts and runbooks for retiring a SharePoint Server 2013 farm (Windows Server 2012 R2) and moving to a supported, fully on-premise platform, including the change from Windows (classic) to claims authentication.

**Read the guide as a website:** https://vip-gun.github.io/shp-mig/ (built from [docs/](docs/) with MkDocs Material).

## Contents

| Page | What it covers |
|---|---|
| [Overview](docs/index.md) | Purpose, background, design decisions, phases |
| [Developer rules](docs/developer-rules.md) | Rules for code under claims, claim format cheat sheet |
| [Inventory exercises](docs/inventory.md) | Farm, customisations, users, permissions |
| [Code and data scan](docs/code-scan.md) | Finding code and data that break under claims |
| [Test farm and conversion](docs/test-and-conversion.md) | Test farm, conversion rehearsal, validation suite |
| [Runbooks and checklist](docs/runbooks.md) | Compatibility work, production conversion, version hop, cut-over |

Scripts are in [scripts/](scripts/) (index: [scripts/README.md](scripts/README.md)). They have **not** been run against a real farm: test on a non-production farm first.

## Preview the site locally

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-docs.txt
mkdocs serve        # http://127.0.0.1:8000
```

## Publishing

Pushing to `main` runs [.github/workflows/docs.yml](.github/workflows/docs.yml), which builds the site (`mkdocs build --strict`) and deploys it to GitHub Pages. One-time setup: repo **Settings → Pages → Build and deployment → Source: GitHub Actions**.

For internal hosting instead, run `mkdocs build` and serve the generated `site/` folder from any web server (IIS, nginx).

> GitHub Pages sites are public unless your plan supports private Pages. Review the content before publishing.
