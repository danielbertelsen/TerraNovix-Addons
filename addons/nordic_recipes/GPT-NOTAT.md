# Nordic Recipes: notat til GPT og neste økt

**Hva det er:** gjenstandslista og (senere) oppskriftsvinduet, bygget som en vanlig addon så andre kan lage sin egen variant. Alt tungt ligger i core: elementet `catalog` (søk i C++, tegner bare siden som vises), sidepaneler (`dock = true`) og taster over gjenstander (`context = "item"`). Se `docs/api/` og «Vinduer fra addons» i spillrepoet.

| Fil | Gjør |
|---|---|
| `src/main.lua` | Åpner sidepanelet når spilleren kommer inn, tasten I skjuler og viser det, klikk i kreativ gir gjenstanden. |

**Plan:** 0.2 viser oppskrifter (core-punkt 628 og 629: felles oppskriftsregister og oppskriften vist som i maskinen), 0.3 favoritter til venstre og Shift-klikk som legger inn ingrediensene (punkt 630). Planen og skissen: https://claude.ai/artifact/MMPkZxQ2CmwZrDYKQHH5gB.

**Ikke gjort:** at lista er skjult huskes ikke til neste gang spilleren kommer inn.
