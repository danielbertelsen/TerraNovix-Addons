# Nordic Ores: endringer

## 0.2.3
- Knuseren tar nå alle 16 metaller (ikke bare kobber): 1 malm gir 2 knust, og knust metall smeltes 1:1 til barre (totalt 2×).
- Nye gjenstander `nordic_ores:crushed_<metall>` (15 nye) med plassholdertekstur (gjenfarget kobbertekstur, skal tegnes på nytt) og tagg `nordic_ores:crushed_materials`.
- Knusevinduet viser én rad per metall som ligger i maskinen; «legg inn», «ta tilbake» og «ta ut» virker på alle.
- Grense: motoren tillater 32 buffere per maskin, og 16 inn + 16 ut fyller dem. Malm fra andre addoner kan derfor ikke legges til ennå (API-hull, se oppgavelisten).
- `docs/` har spesifikasjon og implementeringsplan.
