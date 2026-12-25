# Nordic Recipes: notat til GPT og neste økt

**Hva det er:** gjenstandslista og (senere) oppskriftsvinduet, bygget som en vanlig addon så andre kan lage sin egen variant. Alt tungt ligger i core: elementet `catalog` (søk i C++, tegner bare siden som vises), sidepaneler (`dock = true`) og taster over gjenstander (`context = "item"`). Se `docs/api/` og «Vinduer fra addons» i spillrepoet.

| Fil | Gjør |
|---|---|
| `src/recipes.lua` | Panelet til venstre: henter oppskrifter (`recipes.for_item`, `recipes.uses`, `production.recipes`), gjør dem om til elementet `recipe`, tastene R og U, blaing og klikk videre. |
| `src/main.lua` | Åpner sidepanelet når spilleren kommer inn, tasten I skjuler og viser det, klikk i kreativ gir gjenstanden. |

**Plan:** 0.3 favoritter til venstre og Shift-klikk som legger inn ingrediensene (punkt 630). Planen og skissen: https://claude.ai/artifact/MMPkZxQ2CmwZrDYKQHH5gB.

**Ikke gjort:** at lista er skjult huskes ikke til neste gang spilleren kommer inn. Ingen tilbake-knapp i oppskriftene. «Brukes i» finner ikke maskinoppskrifter som tar gjenstanden gjennom en #merkelapp. Opplåsinger (`requires_unlock`) vises ikke.
