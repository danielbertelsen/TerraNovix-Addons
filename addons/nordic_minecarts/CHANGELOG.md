# Nordic Minecarts

## 0.6.1
- Vekseldrevet virker også når det står 3 blokker fra sporvekselen, slik guiden sier (punkt 841). Før virket det bare opptil 2.

## 0.6.0
- **Signaler styrer sporet** (punkt 776): med Nordic Circuits slår signal drivskinna på og slipper bremseskinna, og når signalet går, går de tilbake.
- **Vekseldrev:** ny blokk ved en sporveksel. Signal gir avgrening, uten signal rett fram.

## 0.5.0
- **Drivskinner, bremseskinner og signalskinner** (punkt 799): plater du setter midt mellom skinnene. Drivskinna sender vogna 64 blokker videre uten fører, bremseskinna stanser den, og signalskinna gir signal til Nordic Circuits mens en vogn er på den. Driv- og bremseskinner slås av og på med høyreklikk, og en vogn som står der, kjører videre.
- **Koble vogner** med vognkroken. Kjør fra hvilken som helst vogn i rekka.
- **Gruvevogn med kiste** (27 plasser).
- **Ta opp vogner** med snik + høyreklikk med skinnetanga. En vogn som hogges i stykker, gir vogna tilbake.
- Sett deg i en vogn med høyreklikk og tom hånd. En ny vogn settes på sporet med nesa dit du ser, og inntil vogna som står der.
- **Skinneleggeren heter nå skinnetang**, og har fått nytt ikon (punkt 765).

## 0.4.0
- **Skinnenøkkelen er fjernet.** Ta bort skinner med snik + høyreklikk med skinneleggeren.

## 0.3.0
- **Guideboka** (tast P): egne sider om skinner, sporveksler og kjøring, på norsk og engelsk.
- **Skinneleggeren fjerner også skinner:** snik + høyreklikk på skinnen, og du får skinnene tilbake. Skinnenøkkelen virker som før.
- Krever en ny core (`curve_tool_sneak_use`).

## 0.2.4
- Vogna går jevnt over skinneskjøtene (punkt 735). Før bremset den nesten til stopp i hver skjøt, fordi hver skinne var en egen bane. Nå settes skinnene foran sammen til én rute, og vogna bremser bare der sporet tar slutt.
- Vogna snur ikke lenger om der to skinner er lagt hver sin vei.

## 0.2.3
- **Ny tekstur:** ikonet for sporvekselnøkkelen.

## 0.2.2
- Sider i guideboka (punkt 624).

## 0.2.1
- **Nye teksturer:** plassholderne er byttet med ferdige teksturer i 64×64.

## 0.2.0
- Bruker kurveverktøyet fra core 0.81 (punkt 523): skinneleggeren legger endene midt i blokka (`center`), musehjulet endrer buradius (`radius` 3–32, standard 8) og en ende midt på en skinne lager en sporveksel (`split`).
- Skjøter og sporveksler: i enden av en bane spør vogna core (`curves.at_point`) og fortsetter på skinnen som peker videre i kjøreretningen. Ved en sporveksel bestemmer sporvekselnøkkelen (ny) om den tar rett fram eller avgrening; valget lagres per blokk.

## 0.1.1
- Vogna kjører videre over skjøten til neste skinne (hver legging er sin egen bane; i enden hopper den over på en skinne som starter eller slutter innen 2 blokker).

## 0.1.0
- Skinner 1 blokk brede (to skinner + sviller) som en 3D-kurveprofil med ekte kurver og stigning. Skinnelegger (`rail_tool`: klikk start, klikk slutt, 1 skinne per 2 blokker), skinnenøkkel som tar skinnene bort, og en gruvevogn (subgrid på skinnebanen) som spilleren sitter i og styrer med W/S (Shift = fortere).
