# GTL iOS — mi miatt dobhatják vissza

Állapot: 2026. október 3., `main` munkafa (nincs commitolva), verzió 1.0.1 (33). Előzmény: [gtl-ios-decline-fix-plan-hu.md](gtl-ios-decline-fix-plan-hu.md), amelynek kódjavításai elkészültek.

## Hogyan olvasd a százalékokat

A százalék becslés, nem mért adat. Azt jelenti: mekkora esélye van annak, hogy **az első beküldésnél ez az ok** visszatartást vagy elutasítást okoz. Az Apple nem közöl elutasítási statisztikát, és egy emberi reviewer döntését senki nem tudja előre. A becslés az irányelv szövegén, a tipikus review-gyakorlaton és az app mostani állapotán alapul.

A százalékok nem adódnak össze: egy beküldést több ok is megfoghat egyszerre, és a legtöbb ok független a többitől. Durva összbecslés: **az első beküldés kb. 55–65% eséllyel megy át** visszajelzés nélkül. A különbség nagy része az 1. ponton múlik, ami egy előre elkészített videóval nagyrészt kivédhető.

Két fajta visszajelzés van:

- **Information Needed (információkérés):** a review megáll, egy kérdést kapsz. Válasz után folytatódik. Napokat veszít, de nem kell új build.
- **Rejected (elutasítás):** a binárison vagy a metaadaton változtatni kell, utána újra beküldöd.

## Összefoglaló, valószínűség szerint

| # | Becsült esély | Irányelv | Röviden | Fajta |
| --- | --- | --- | --- | --- |
| 1 | 30% | 2.1, 2.5.4 | Videót kérnek a háttér-helymeghatározásról | Információkérés |
| 2 | 10% | 2.1, 2.5.4 | A zárolt képernyős rögzítés valódi iPhone-on nem működik | Elutasítás |
| 3 | 8% | 2.1 | Hiba vagy rossz elrendezés mobilhálózatos iPaden | Elutasítás |
| 4 | 6% | 2.1 | Összeomlás vagy hibás folyamat egy le nem tesztelt ágon | Elutasítás |
| 5 | 5% | 5.1.1 | Kérdés: miért kell háttér-hely, és miért pontos hely | Információkérés |
| 6 | 4% | 2.3.3, 2.3.7 | A képernyőképek vagy a leírás eltér a futó apptól | Elutasítás (metaadat) |
| 7 | 3% | 4.2, 4.0 | Minimális funkcionalitás vagy minőségi megjegyzés | Elutasítás |
| 8 | 2% | 5.2.1 | Térképjogok: Apple-logó, OSM, Turistautak jelölés | Elutasítás |
| 9 | 2% | 5.1.2 | Az adatvédelmi címke (Data Not Collected) kérdéses | Információkérés |
| 10 | 1% | 1.4.1, 1.4.3 | Vezetés közbeni használat, biztonság | Elutasítás |
| 11 | 1% | 5.2.2 | A letöltési tükör feltételei | Elutasítás |
| 12 | <1% | 2.3.1 | Rejtett vagy nem dokumentált funkció | Elutasítás |
| 13 | <1% | 5.1.1 | Az adatvédelmi lap elérhetetlen vagy eltér | Elutasítás |
| 14 | <1% | Exportszabály | Titkosítási nyilatkozat | Feltöltési akadály |

Külön, mert nem review-elutasítás: **foglalt áruházi név, 10–15%**. Lásd a végén.

---

## 1. Videót kérnek a háttér-helymeghatározásról — 30%

**Miért:** Az app `UIBackgroundModes` = `location` kulccsal érkezik. Az Apple az ilyen appoknál gyakran nem hiszi el szóra, hogy a háttérmód indokolt, és egy valódi eszközön készült videót kér, amelyen látszik a funkció és a kék helyjelző. A reviewer sokszor szimulátoron vagy íróasztalnál néz, ahol a zárolt képernyős rögzítést nem tudja kipróbálni. Ez a leggyakoribb ok a háttér-helyet használó navigációs appoknál.

**Mi van már kész:** A review-jegyzet ([appstore-upload-todo-hu.md](appstore-upload-todo-hu.md), 17. lépés) pontosan leírja a lépéseket: Start, zárolás, kék jelző, Stop; „Az app használata közben” engedély, Mindig kérés nincs.

**Hogyan javítható:**

1. Valódi iPhone-on készíts egy 1–2 perces képernyőfelvételt (Vezérlőközpont → Képernyőfelvétel). A képernyőfelvétel zároláskor leáll, ezért zárolás helyett az appot küldd háttérbe; az app kódjában a zárolás és a háttér ugyanaz az út. Menete: Indítás a Térkép fülön, Home gesztus vagy egy másik app megnyitása, a kék jelző látszik az óránál vagy a Dynamic Islanden, 1–2 perc séta vagy utazás, koppintás a kék jelzőre, a nyomvonalon a háttérben töltött szakasz is rajta van, Leállítás, a kezdőképernyőn a jelző már nem látszik.
   - Ha a zárolást is mutatni akarod: egy másik telefonnal filmezd a GTL-t futtató iPhone-t (Indítás, zárolás, séta, feloldás, kék jelző, folytonos nyomvonal).
2. Töltsd fel nem nyilvános linkre (például iCloud-megosztás vagy nem listázott videó), és a linket írd a review-jegyzet végére: „Demo video of background location recording (While Using the App, app in the background): …”.
3. Ha videó nélkül küldöd be, és kérik, ugyanezt a felvételt töltsd fel válaszként a Resolution Centerben.

Videóval az esély kb. 5–10%-ra csökken.

## 2. A zárolt képernyős rögzítés valódi iPhone-on nem működik — 10%

**Miért:** A H2 javítás óta a zárolt rögzítés „Az app használata közben” engedéllyel, `CLBackgroundActivitySession`-nel megy, Mindig engedély nélkül. Ez az Apple által dokumentált út, és a szimulátorban a háttérbe küldött app tovább írta a pontokat (15 → 26 → 36 pont egy perc alatt). A szimulátor viszont nem tud zárolni, és valódi eszközön még senki nem próbálta ki. Ha valamiért nem megy, a fő funkció hibás, ami biztos elutasítás.

**Hogyan javítható:**

1. Valódi iPhone, tiszta telepítés (az appot előbb töröld), „Az app használata közben” engedély, Pontos hely be. Beállítás: Beállítások → Adatvédelem és biztonság → Helymeghatározás → az app sora („GTL GPS útvonal napló” vagy „GPS Track Logger”) → „Az app használata közben”, és a „Pontos hely” kapcsoló bekapcsolva. Tiszta telepítésnél ugyanez az első engedélyablakban: „Engedélyezés az app használata közben”, a térkép bal felső sarkában „Pontos: Be”.
2. Indítás, zárolás, 10–15 perc mozgás, feloldás. Zárolt képernyőn a kék jelző nem látszik, ez rendben van. Feloldás után, a kezdőképernyőn vagy egy másik appban, az óra körül (Dynamic Islandes iPhone-on a sziget bal oldalán) kék háttér vagy kék kapszula látszik, a helynyíllal: ez a jelző. Az appot megnyitva a nyomvonalnak folytonosnak kell lennie, a zárolás alatti szakasszal együtt.
3. Ugyanez a Home-ra küldött appal, néhány percig.
4. Kényszerített bezárás rögzítés közben: a rögzítés leáll, és magától nem indul újra (ez a várt viselkedés).

Ha ez a teszt átmegy, ez a pont kb. 1%-ra esik, és közben az 1. pont videója is elkészül.

## 3. Hiba vagy rossz elrendezés mobilhálózatos iPaden — 8%

**Miért:** A target csak iPhone (`TARGETED_DEVICE_FAMILY = 1`), de az Apple az iPhone-appokat iPaden is futtatja kompatibilitási módban, és a review gyakran iPaden történik. Az `UIRequiredDeviceCapabilities` (`gps`, `location-services`) a csak Wi-Fi-s iPadeket kizárja, a mobilhálózatos iPadeket nem: azokban van GPS, így az app ott is telepíthető. iPaden az app még nem futott.

**Hogyan javítható (két út):**

- **Teszt:** iPad szimulátoron és lehetőleg valódi, mobilhálózatos iPaden végigmenni: nyilatkozat, a négy fül, minden menüpont, letöltés, megosztás, Indítás és Leállítás. Ha minden rendben, a kockázat kb. 2%.
- **Teljes kizárás:** az `UIRequiredDeviceCapabilities` kapjon `telephony` értéket is. Ekkor egyetlen iPadre sem kerül fel, és a review is iPhone-on történik. Hátránya, hogy valótlan (az app nem telefonál), és csak az első kiadásban állítható be; egy későbbi frissítésben nem lehet új eszközkövetelményt hozzáadni. Ezzel a pont kb. 0%, cserébe 1% körüli esély, hogy a `telephony`-ra rákérdeznek.

## 4. Összeomlás vagy hibás folyamat egy le nem tesztelt ágon — 6%

**Miért:** A unit tesztek (51 db) és a szimulátoros ellenőrzés átment, és a kódban nincs `try!`, `as!`, `fatalError`. A beküldés előtti változtatások viszont sok helyet érintettek (indítási út, letöltés, export, térkép-margó), és több ág csak valódi eszközön mutatja meg magát: nagy letöltés mobilhálózaton, letöltés közbeni app-kilövés, megosztás GPX/KMZ-vel, megtagadott engedély figyelmeztetése.

**Hogyan javítható:**

1. Release build TestFlighton keresztül a saját iPhone-odra (nem Xcode-ból futtatva, mert az más környezet).
2. Végigmenni: első indítás, engedély megtagadása majd engedélyezése, Indítás / Leállítás, egy útvonal mentése, GPX és KMZ megosztás, egy kis OSM-régió letöltése Wi-Fin és mobilhálózaton, Turistautak letöltése, Rögzített pontok, Hibanapló.
3. Legalább egy külső TestFlight-tesztelő, aki nem ismeri az appot.

Teszt után kb. 2%.

## 5. Kérdés: miért kell háttér-hely és pontos hely — 5%

**Miért:** Az 5.1.1 adatminimalizálást vár. A reviewer megkérdezheti, miért kell az appnak háttérben helyet olvasnia, és miért nem elég a csökkentett pontosság.

**Mi van már kész:** Mindig engedélyt az app nem kér. A háttér-hely csak a Start után, a Stopig fut, kék jelzővel. A pontos hely indoklása (`PreciseRoute`) és az engedélyszövegek konkrétak, mindkét nyelven. A review-jegyzet ezt leírja.

**Hogyan javítható:** Kódváltozás nem kell. Ha kérdezik, válasz a Resolution Centerben: a nyomvonal-rögzítés a fő funkció; csökkentett pontossággal a pontok több száz méterre szórnak, ezért a nyomvonal használhatatlan; a háttér-hely csak a felhasználó által indított rögzítés alatt fut.

## 6. A képernyőképek vagy a leírás eltér a futó apptól — 4%

**Miért:** A 2.3.3 szerint a képnek a futó appot kell mutatnia. Mind a nyolc kép a mostani felületről készült. Az `05` és a `06` világos módú felvételből sötét színekre lett átszínezve, a tartalom változatlan. Az app sötét módot is támogat, tehát ez a felület létezik. A kockázat abból jön, hogy a reviewer világos módban nézi az appot, és a képek sötétek; ez ritkán okoz gondot. A magyar lokalizációhoz nincs magyar felületű képkészlet; az angol képek feltölthetők a magyar oldalra is, ez nem elutasítási ok.

**Hogyan javítható:**

1. Feltöltés előtt minden képet vess össze a feltöltött builddel.
2. A leírás és a képfeliratok ne ígérjenek olyat, amit az app nem tud (most nem ígérnek).
3. Opcionálisan: magyar rendszernyelvű, valódi sötét módú felvételek a magyar oldalra.

## 7. Minimális funkcionalitás vagy minőségi megjegyzés — 3%

**Miért:** A 4.2 a túl egyszerű appokat fogja meg. A GTL saját funkciókat ad (rögzítés, sebességszínezés, offline OSM-renderelés, GPX/KMZ export, barométer, iránytű), tehát ez nem valószínű. Apró minőségi megjegyzés (4.0) előfordulhat, például ha egy szöveg levágódik nagy betűméretnél.

**Hogyan javítható:** Nagy dinamikus betűmérettel (Beállítások → Kisegítő lehetőségek → Kijelző és szövegméret) egyszer végigkattintani a képernyőket; ami levágódik, azt javítani.

## 8. Térképjogok: Apple-logó, OSM, Turistautak — 2%

**Miért:** A MapKit feltételei szerint az Apple-logó és a Legal link nem takarható. Az OSM-adatnál (ODbL) és a Turistautak-adatnál hivatkozás kell.

**Mi van már kész:** A térkép alsó margója az alsó vezérlők mért magasságát követi; szimulátorban, naplózás közben, nyitott sebességskálával a logó és a Legal szabad. Offline módban a sarokban „© OpenStreetMap contributors” vagy „© Turistautak.hu”, a Névjegyben OSM, Turistautak és MapLibre licenc.

**Hogyan javítható:** Valódi iPhone-on, online térképen, nyitott sebességskálával egyszer megnézni, hogy a Legal koppintható.

## 9. Az adatvédelmi címke kérdéses — 2%

**Miért:** A címke „Data Not Collected”, miközben az app helyet használ. A reviewer rákérdezhet. Az Apple meghatározása szerint az számít gyűjtésnek, ami elhagyja a készüléket, és a fejlesztőhöz vagy partneréhez kerül. A nyomvonal a telefonon marad, a MapKit-kéréseket az Apple szolgálja ki, harmadik félhez a tárolt adat nem kerül; ezt az app, a nyilatkozat és a leírás egyformán mondja.

**Hogyan javítható:** Kódváltozás nem kell. Ha kérdezik: a helyadatot a fejlesztő nem kapja meg, a nyomvonal csak a felhasználó saját GPX/KMZ-exportjával hagyja el a telefont. Ha mégis ragaszkodnak, a Connectben „Precise Location, not linked, App Functionality” jelölhető, és a manifestbe visszakerül a megfelelő bejegyzés; ehhez új build kell.

## 10. Vezetés közbeni használat — 1%

**Miért:** Az app autós és motoros használatot is kínál. Az 1.4 a felhasználót veszélyeztető használatot nézi.

**Mi van már kész:** Az első képernyő kimondja: vezetés közben ne használd az appot. Az app nem kér interakciót menet közben.

**Hogyan javítható:** Kódváltozás nem kell.

## 11. A letöltési tükör feltételei — 1%

**Miért:** Az 5.2.2 szerint harmadik fél szolgáltatását a feltételei szerint kell használni. Az OSM-fájlok a Hochschule Esslingen HTTPS-tükréről jönnek, amelyet a Mapsforge maga ajánl gyors letöltésre. A reviewer ezt ritkán nézi.

**Hogyan javítható:** Kódváltozás nem kell. Hosszabb távon saját tárhely vagy CDN a kiválasztott régióknak (az ODbL ezt megengedi, hozzárendeléssel).

## 12. Rejtett vagy nem dokumentált funkció — <1%

**Miért:** A korábbi hétszeres és háromszoros koppintás megszűnt. A hibanapló a Névjegy Hibanapló gombja, a rögzített pontok a Mentett útvonalak menüjének Recorded points pontja; mindkettő szerepel a Súgóban és a nyilatkozatban.

**Hogyan javítható:** Nincs teendő.

## 13. Az adatvédelmi lap elérhetetlen vagy eltér — <1%

**Miért:** A lap él, és 2026. október 3-án bájtra azonos a repóban lévő [docs/gtl-ios-private-policy.html](docs/gtl-ios-private-policy.html) fájllal. Leírja a „használat közben” zárolt rögzítést, a tükröt, a harmadik félről szóló mondatot, Google Fonts nélkül.

**Hogyan javítható:** Minden további nyilatkozat-változás után újra kitenni a KLHome `gh-pages` ágára, és böngészőből ellenőrizni.

## 14. Titkosítási nyilatkozat — <1%

**Miért:** Az `ITSAppUsesNonExemptEncryption` = hamis, minden hálózati kérés HTTPS. Ez a mentesített kategória.

**Hogyan javítható:** Nincs teendő. A Connect a buildnél nem kérdez rá.

---

## Nem review-elutasítás: foglalt áruházi név — 10–15%

**Miért:** Az áruházi névnek egyedinek kell lennie. 2026. október 3-án pontosan „GPS Track Logger” nevű app nem szerepelt a nyilvános keresésben (USA, Magyarország, Egyesült Királyság, Németország), csak hasonlók, például „iRoutesShare -GPS Track Logger” és „GPS Tracks & Logger - MyGPSLog”. Egy ki nem adott vagy visszavont app nevét a keresés nem mutatja, de a Connect foglaltnak jelezheti.

**Hogyan javítható:** A Connect-rekordot minél előbb hozd létre, ezzel a név lefoglalódik. Ha foglalt, a tartalék: **GTL GPS Track Logger**. Ilyenkor csak az áruházi név változik; a kezdőképernyő neve maradhat.

---

## A legtöbbet hozó lépések, sorrendben

1. **Zárolt séta valódi iPhone-on, közben képernyőfelvétel** (2. pont), a videó linkje a review-jegyzetbe (1. pont). Ez a kettő együtt kb. 40%-nyi kockázatot visz le 10% alá.
2. **Döntés az iPadről** (3. pont): teszt mobilhálózatos iPaden, vagy `telephony` a teljes kizáráshoz.
3. **TestFlight-kör** Release builddel és egy külső tesztelővel (4. pont).
4. **A Connect-rekord korai létrehozása** a név lefoglalásához.
5. A többi pontnál nincs kódteendő; ha kérdeznek, a fenti válaszok elegendők.
