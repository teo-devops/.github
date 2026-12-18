# teo-devops/.github

Controles comunes para los repos de teo-devops.

| Pieza | Qué hace |
|---|---|
| `.github/workflows/baseline.yml` | Workflow reutilizable: gitleaks, términos privados, actionlint, actions fijadas por SHA, shellcheck, yamllint |
| `scripts/check-terms.sh` | Busca términos de una lista privada en árbol, ficheros sin versionar, autores, mensajes e historial. Solo imprime `fichero:línea`, nunca el término |
| `hooks/pre-commit` | Hook local: términos (solo árbol) + `gitleaks --staged` |

## Adoptarlo en un repo

```yaml
jobs:
  baseline:
    uses: teo-devops/.github/.github/workflows/baseline.yml@<sha>
    secrets: inherit
```

Y el secret `TERMS` en el repo (una regex extendida por línea):

```bash
gh secret set TERMS -R teo-devops/<repo> < ~/.config/teo-devops/employer-terms.txt
```

La lista **no** se versiona en ningún repo.

## Hook local

```bash
git config core.hooksPath ~/projects/private/dotgithub/hooks
```
