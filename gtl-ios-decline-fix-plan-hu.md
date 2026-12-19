# GTL iOS — elutasítást megelőző javítási terv

Átnézés dátuma: 2026. október 2. Átnézett állapot: `main`, 061636b commit, verzió 1.0.1 (33).

Alap: az `app-decline-hu.md` Apple-fejezete (2.1, 2.3, 2.5, 4.x, 5.1, 5.2 pontok), a teljes `gtl/` forrás, a `gtl.xcodeproj`, az `Info.plist`, az `InfoPlist.xcstrings`, a `PrivacyInfo.xcprivacy`, a `docs/` képei és az adatvédelmi lap, valamint a korábbi [gtl-ios-review-hu.md](gtl-ios-review-hu.md) és [appstore-upload-todo-hu.md](appstore-upload-todo-hu.md).

## Hogyan olvasd

A sorrend Critical, High, Medium, Low. A legvégén a **NON DECLINE** blokk áll: ezek hibák vagy gyengeségek, de a review-t nem állítják meg.

| Szint | Jelentés |
| --- | --- |
| Critical | A reviewer nagy eséllyel belefut az első percekben, és az irányelv egyértelmű. Beküldés előtt kötelező. |
| High | Gyakori elutasítási ok, ha a reviewer azt az ágat választja (megtagadott engedély, „app használata közben”). Beküldés előtt javítandó. |
| Medium | Akkor üt, ha a reviewer alaposabban néz, vagy ha egy harmadik fél feltétele számon van kérve. |
| Low | Önmagában ritkán elutasítás, de egy másik megjegyzés mellé odaírják. |

Senki nem tudja biztosan megmondani, mit dob vissza egy emberi reviewer. A Critical és High pontoknál az elutasítás valószínű, nem garantált. A besorolás az irányelv szövegén és a tipikus review-gyakorlaton alapul.

## Mit ellenőriztem ténylegesen

- Release build aláírás nélkül (`xcodebuild … -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO`), Xcode 27.0, iOS 27.0 SDK: **BUILD SUCCEEDED**, egy figyelmeztetéssel (hiányzó `AccentColor`).
- A 36 OSM-régió és a Turistautak letöltési címe HTTP HEAD kéréssel, ma.
- Az adatvédelmi lap éles címe: 200-as válasz, a mérete (19 808 bájt) egyezik a `docs/gtl-ios-private-policy.html` fájllal.
- Az ikon: 1024×1024, RGB, alfa nélkül.
- A MapLibre 6.31.0 keretrendszer a buildben tartalmaz saját `PrivacyInfo.xcprivacy` fájlt.

Amit **nem** tudtam ellenőrizni: futás valódi iPhone-on és iPaden, a zárolt képernyős rögzítés, a TestFlight-feldolgozás, és az App Store Connect mezői. Ezekre a tervben külön tesztlépés van.

## Összefoglaló tábla

| # | Szint | Irányelv | Röviden |
| --- | --- | --- | --- |
| C1 | Critical | 2.1 | A letöltési katalógus 36 eleméből 10 nem tölthető le (8 halott cím, 2 túl nagy fájl) |
| C2 | Critical | 2.3.3 | A feltöltési útmutató rajzolt mockup képeket jelöl ki képernyőképnek |
| H1 | High | 2.1, 5.1.1 | Megtagadott helynél a Start és a helyzetgomb a Térkép fülön csendben nem csinál semmit |
| H2 | High | 2.5.4, 5.1.1 | „Az app használata közben” engedéllyel a zárolás megállítja a rögzítést, pedig a háttérmód deklarálva van; az app szükségtelenül Mindig engedélyt kér |
| M1 | Medium | 2.3.1 | Két rejtett képernyő (hétszeres és háromszoros koppintás) |
| M2 | Medium | 5.2.2 | A Mapsforge főszerver nem tömeges letöltésre való |
| M3 | Medium | 5.2.1, MapKit feltételek | A HUD és az üres felirat-chip takarja az Apple térkép logóját és a Legal linket |
| M4 | Medium | 2.1 | iPad kompatibilitási mód és iOS 27 nincs letesztelve |
| L1 | Low | 5.1.2 | Az adatvédelmi címke „gyűjtött adat”-ot mond, a nyilatkozat azt, hogy semmi nem megy a fejlesztőhöz |
| L2 | Low | 4.0 | Start/Stop és a mértékegységek nincsenek magyarul |
| L3 | Low | 2.3 | A névjegy `UIDevice.current.name` sora mindig „iPhone”-t ír |
| L4 | Low | 2.3.7 | Az „EU” előtag nem EU-tag országokon |
| L5 | Low | — | Hiányzó `AccentColor`, `CFBundleName` = `gtl` |

---

## Critical

### C1. A letöltési katalógus 36 eleméből 10 nem működik

**Állapot (2026. október 3.): javítva.** A nyolc út javítva, a `maxOsmBytes` 5 GiB, a lista sora mutatja a méretet, és új hálózati teszt van (`gtlTests/MapCatalogNetworkTests.swift`, futtatás: `TEST_RUNNER_GTL_NETWORK_TESTS=1 xcodebuild test … -only-testing:gtlTests/MapCatalogNetworkTests`). Mind a 37 cím 200-at ad, és belefér a plafonba.

**Hol:** [gtl/Maps/MapCatalog.swift:13-50](gtl/Maps/MapCatalog.swift#L13-L50) (a címek), [gtl/Maps/MapCatalog.swift:70](gtl/Maps/MapCatalog.swift#L70) (a 2 GiB-os plafon), [gtl/UI/TrackerModel.swift:978-986](gtl/UI/TrackerModel.swift#L978-L986) (a hibaüzenet), [gtl/UI/SecondaryScreens.swift:180-184](gtl/UI/SecondaryScreens.swift#L180-L184) (a lista).

**Mi a probléma:** A `download.mapsforge.org` szerveren a fájlok egy része más néven van, mint a katalógusban. A mai HEAD kérések eredménye:

| Katalóguselem | A kódban lévő út | Válasz | A szerveren létező út |
| --- | --- | --- | --- |
| EU Czech Republic | `europe/czech_republic.map` | 404 | `europe/czech-republic.map` (606 MB) |
| EU England | `europe/great_britain/england.map` | 404 | `europe/united-kingdom/england.map` |
| EU Scotland | `europe/great_britain/scotland.map` | 404 | `europe/united-kingdom/scotland.map` |
| EU Wales | `europe/great_britain/wales.map` | 404 | `europe/united-kingdom/wales.map` |
| EU Ireland | `europe/ireland.map` | 404 | `europe/ireland-and-northern-ireland.map` |
| US California | `north-america/united-states/california.map` | 404 | `north-america/us/california.map` (897 MB) |
| US New York | `north-america/united-states/new-york.map` | 404 | `north-america/us/new-york.map` (378 MB) |
| US Texas | `north-america/united-states/texas.map` | 404 | `north-america/us/texas.map` (597 MB) |
| EU Germany | `europe/germany.map` | 200, 3,23 GB | nagyobb, mint a 2 GiB-os `maxOsmBytes` |
| EU France | `europe/france.map` | 200, 3,50 GB | nagyobb, mint a 2 GiB-os `maxOsmBytes` |

A 404-es elemeknél a `DownloadSize.contentLength` `nil`-t ad, a lista tetején ez jelenik meg: „A letöltés mérete nem olvasható.” Németországnál és Franciaországnál: „A fájl nagyobb, mint amit ez a letöltés enged.” Brazília 2,14 GB, ez 6 MB-tal fér a plafon alá, tehát a következő szerveroldali frissítésnél ez is kiesik.

A másik 26 régió és a Turistautak (116 MB) cím 200-at ad.

**Miért probléma:** A 2.1 (App Completeness) a leggyakoribb elutasítási ok: nem működő gomb, hibás funkció. Az Apple review csapata túlnyomórészt az Egyesült Államokban dolgozik. A három amerikai elem mindegyike hibát ad, tehát ha a reviewer a saját környékét próbálja letölteni, a funkció az ő szemében egyszerűen nem működik. A review-jegyzet ráadásul külön felhívja a figyelmet az offline térképre.

**Javítás:**

1. A nyolc út javítása a fenti táblázat utolsó oszlopa szerint.
2. Németország és Franciaország: vagy kikerül a listából, vagy a plafon emelkedik (például 4 GiB), vagy az ország helyett a szerveren meglévő kisebb bontás kerül be. A plafon emelésénél a szabad hely ellenőrzése már ma is a valós `Content-Length` alapján fut, tehát ez biztonságos. Brazília miatt a plafon mindenképp kapjon tartalékot.
3. Egy teszt, ami a katalógus minden elemére HEAD kérést küld, és elbukik, ha a válasz nem 200, vagy a méret nagyobb a plafonnál. Ezt beküldés előtt kézzel kell futtatni (hálózatot igényel, ezért ne a normál unit teszt része legyen).
4. A lista sora mutassa a fájl méretét, hogy a reviewer és a felhasználó a koppintás előtt lássa, mire számítson.

**Miért oldja meg:** Minden látható Letöltés gomb tényleg letölt. A teszt megfogja, ha a szerver később átnevez egy fájlt, vagy egy fájl kinövi a plafont, így a hiba a beküldés előtt derül ki, nem a review-n.

### C2. A feltöltési útmutató rajzolt mockupokat jelöl ki képernyőképnek

**Állapot (2026. október 3.): részben javítva.** A mockupok törölve. A nyolc valódi kép (bájtra azonos a korábbi `docs/screenshots/` készlettel) és a splash kép a `docs/images/app-store/` alá került, a README-k és az `appstore-upload-todo-hu.md` 15. lépése erre mutat. A `05-offline-maps.png` a C1 utáni felületet mutatja (2026. október 3.). Nyitott: nincs magyar felületű készlet (3. pont).

**Hol:** [appstore-upload-todo-hu.md](appstore-upload-todo-hu.md) 15. lépés, a `docs/images/app-store/iphone-6.9-inch/en/` és `…/hu/` mappa négy-négy képe.

**Mi a probléma:** Megnéztem a képeket. A `docs/images/app-store/…/01-map.png` és `04-saved-tracks.png` nem a futó appból készült: kézzel rajzolt, világos sémájú vázlat sematikus utakkal, kördiagram-szerű parkokkal, kitalált státuszsorral. A valódi felület ettől láthatóan eltér:

- a mentett útvonalak kártyáján a valódi appban miniatűr, távolság, idő, átlag- és maximális sebesség van, a jelölőkör jobb oldalon (a mockupon csak dátum és típus, a kör bal oldalon);
- a valódi térképen három kerek gomb van bal felül (törlés, helyzet, keresés), réteggomb és sebességskála-lista jobb alul, a MapLibre logó bal alul (a mockupon ezek egyike sincs);
- a valódi alsó eszközsor és a fülsáv ikonjai mások.

Ugyanakkor a `docs/screenshots/iphone-6.9-inch/` mappában nyolc **valódi** képernyőkép van (1320×2868, alfa nélkül), készülékkeretben, marketingfelirattal. Ezek a futó appot mutatják.

**Miért probléma:** A 2.3.3 szerint a képernyőképnek az appot használat közben kell mutatnia, nem pusztán grafikát. A rajzolt mockup, amely eltér a tényleges UI-tól, az `app-decline-hu.md` 4. pontjának első tipikus esete. A reviewer a képeket a futó app mellé teszi.

**Javítás:**

1. A feltöltéshez a `docs/screenshots/iphone-6.9-inch/` valódi képei menjenek. A `docs/images/app-store/iphone-6.9-inch/` mockupjait ne töltsd fel; a legtisztább, ha a mappa kikerül a repóból, hogy később se keveredjen.
2. Az `appstore-upload-todo-hu.md` 15. lépésének táblázata a valódi fájlokra mutasson.
3. A valódi készlet jelenleg csak angol. A magyar lokalizációhoz vagy ugyanez a nyolc kép megy (az Apple elfogadja, de a felirat angol marad), vagy készül magyar rendszernyelvű sorozat magyar marketingfelirattal. Az utóbbi a helyes.
4. Feltöltés előtt minden képet vess össze a 33-as (vagy az aktuális) builddel. Ha a C1, H1 vagy H2 javítása megváltoztat egy képernyőt (például az offline térképek listáját vagy a Start utáni lapot), az a kép újra készüljön.
5. A `01-map.png` felirata „Live track on offline OpenStreetMap maps”. Ez igaz, de az első kép az online Apple térkép helyett az offline módot mutatja. Maradhat, a leírás mindkettőt említi.

**Miért oldja meg:** A listaoldal képei ugyanazt a felületet mutatják, amit a reviewer a telefonján lát, így a 2.3.3 összevetésen nincs eltérés.

---

## High

### H1. Megtagadott helynél a Start és a helyzetgomb a Térkép fülön nem csinál semmit

**Állapot (2026. október 3.): kód kész, eszközteszt hátra. Megtagadott vagy korlátozott helynél, illetve hiányzó Pontos helynél a Start és a helyzetgomb bármelyik fülön figyelmeztetést ad (`locationBlock`, Beállítások megnyitása / Mégsem). Teszt: `ReviewFixTests.testStartDecisionForEachAuthorization`. Szimulátoros UI-ellenőrzés hátra.**

**Hol:** [gtl/UI/TrackerModel.swift:396-410](gtl/UI/TrackerModel.swift#L396-L410) (`startLogging`), [gtl/UI/TrackerModel.swift:562-577](gtl/UI/TrackerModel.swift#L562-L577) (`locateMe`), [gtl/UI/TrackerModel.swift:429-437](gtl/UI/TrackerModel.swift#L429-L437) (csökkentett pontosság). A magyarázat egyetlen helye: [gtl/UI/TrackerTabs.swift:181-198](gtl/UI/TrackerTabs.swift#L181-L198), a GPS fülön. A [gtl/UI/MapViews.swift](gtl/UI/MapViews.swift) `MapTab` nézete nem olvassa sem a `locationAuthorization`, sem a `preciseLocationRequired` értékét.

**Mi a probléma:** Az app a Térkép fülön indul ([gtl/UI/TrackerModel.swift:67](gtl/UI/TrackerModel.swift#L67)). Ha a hely meg van tagadva:

- a Start csak a `locationAuthorization` mezőt írja át, és visszatér;
- a helyzetgomb ugyanígy;
- csökkentett pontosságnál, ha a felhasználó az ideiglenes pontos helyet is elutasítja, a `preciseLocationRequired` igaz lesz, és a Start megint csendben visszatér.

A magyarázó szöveg és a „Helyzet beállítások” gomb csak a GPS fülön jelenik meg. A Térkép, az Útvonal és az Iránytű fülön a Start gomb halottnak látszik. A korábbi review M7 pontja ezt „javítva” állapotúnak jelöli, de a javítás csak a GPS fülre került.

**Miért probléma:** A reviewerek rutinszerűen megtagadják a helyengedélyt, és megnézik, mi történik. A Térkép fülön állva megnyomják a Startot, és semmi nem történik: ez 2.1-es „a gomb nem reagál” jegyzet. Az 5.1.1 azt is elvárja, hogy megtagadott engedélynél az app elmondja, hogyan lehet bekapcsolni.

**Javítás:** A visszajelzés ne egy fülhöz, hanem a Start gombhoz kötődjön.

1. A `TrackerModel` kapjon egy `locationBlocked` jellegű állapotot (megtagadva / korlátozva / pontos hely kell), amit a `startLogging` és a `locateMe` állít be.
2. A `TrackerScreen` szintjén ([gtl/UI/TrackerTabs.swift:62](gtl/UI/TrackerTabs.swift#L62), a meglévő `.sheet` mellé) egy `.alert` jelenjen meg bármelyik fülön: a már meglévő `locationGate` szöveg, egy „Beállítások megnyitása” gomb (`UIApplication.openSettingsURLString`) és egy „Mégsem”.
3. A GPS fül állandó magyarázata maradhat.
4. UI teszt: megtagadott engedéllyel a Térkép fülön a Start után megjelenik az alert.

**Miért oldja meg:** A megtagadott engedély után a Start minden fülről látható választ ad, és egy koppintással a rendszer Beállításokba visz. A gomb soha nem marad válasz nélkül.

### H2. „Az app használata közben” engedéllyel a zárolás megállítja a rögzítést; a Mindig engedély szükségtelen

**Állapot (2026. október 3.): kód kész, eszközteszt hátra. `BackgroundLogging.isActive` When In Use mellett is igaz rögzítés közben; a Mindig-lap, a `requestAlways()`, a zárolási sor és az `NSLocationAlwaysAndWhenInUseUsageDescription` kikerült; a súgó, a Beállítások, a nyilatkozat, a leírás és a review-jegyzet átírva. Szimulátorban „használat közben” engedéllyel a háttérbe küldött rögzítés tovább írta a pontokat. Hátra: 10–15 perces zárolt séta valódi iPhone-on.**

**Hol:** [gtl/Data/LocationSession.swift:4-8](gtl/Data/LocationSession.swift#L4-L8) (`BackgroundLogging.isActive` csak `.authorizedAlways` mellett igaz), [gtl/Data/LocationSession.swift:66-83](gtl/Data/LocationSession.swift#L66-L83) (`syncBackgroundLogging`), [gtl/UI/TrackerModel.swift:403-404](gtl/UI/TrackerModel.swift#L403-L404) (az Always-lap), [gtl/UI/TrackerTabs.swift:98-107](gtl/UI/TrackerTabs.swift#L98-L107) (a figyelmeztető sor), [gtl/Info.plist:9-12](gtl/Info.plist#L9-L12) (`UIBackgroundModes` = `location`).

**Mi a probléma:** A kód a háttérfrissítést (`allowsBackgroundLocationUpdates`, `CLBackgroundActivitySession`) csak Mindig engedély mellett kapcsolja be. „Az app használata közben” engedélynél a telefon zárolása megállítja a nyomvonalat, és az app ezt egy apró szürke sorral jelzi.

Az iOS ezt nem követeli meg. Ha a helyfrissítés az előtérben indult, a `location` háttérmód deklarálva van, és az `allowsBackgroundLocationUpdates` igaz, akkor a frissítések „Az app használata közben” engedéllyel is folytatódnak zárolt képernyőn és háttérben, a rendszer kék jelzőjével. A `CLBackgroundActivitySession` (iOS 17) kifejezetten erre az esetre készült. A Mindig engedély arra kell, hogy az app úgy kapjon helyet, hogy a felhasználó nem indította el előtérben (geokerítés, jelentős helyváltozás, újraindítás háttérben). A GTL ilyet nem csinál.

**Miért probléma:** Két irányból is kockázat.

- **2.1 / 2.5.4:** A reviewer a rendszerablakban többnyire „Az app használata közben”-t választ, a saját lapunkon pedig a „Csak az app használata közben” gombot. Ezután a nyomvonalrögzítő app zároláskor megáll, miközben a bináris háttér-helymeghatározást deklarál, és a leírás folyamatos nyomvonalat ígér. A fő funkció a leggyakoribb engedély mellett csonka.
- **5.1.1:** Az Apple visszatérően rákérdez, miért kér egy app Mindig engedélyt, ha a funkció „használat közben” engedéllyel is megoldható. Itt megoldható, tehát a kérés az adatminimalizálás elve ellen megy.

**Javítás:**

1. A `BackgroundLogging.isActive` legyen igaz akkor, ha rögzítés fut, és az engedély `.authorizedWhenInUse` **vagy** `.authorizedAlways`. A `syncBackgroundLogging` így mindkét esetben létrehozza a `CLBackgroundActivitySession`-t, és bekapcsolja a háttérfrissítést meg a jelzőt. A munkamenetet továbbra is csak előtérből, a Start gombbal lehet indítani.
2. A Mindig engedély kérése kerüljön ki: az `AlwaysExplanationSheet`, a `requestAlways()` hívás, és az `NSLocationAlwaysAndWhenInUseUsageDescription` kulcs a build beállításokból és az `InfoPlist.xcstrings`-ből. Ha az app sosem kér Mindig engedélyt, a kulcs felesleges.
3. A `recordsWhileLocked` logika és a „Zárolt képernyőn ez a rögzítés megáll” sor megszűnik. Az `isIdleTimerDisabled` csak a „Képernyő bekapcsolva naplózás közben” kapcsolót kövesse.
4. A `NSLocationWhenInUseUsageDescription` szövege mondja ki a zárolt képernyőt, például: „A GTL a helyzetedet az útvonal rögzítéséhez és a térképen való mutatáshoz használja. A Start után a rögzítés zárolt képernyőn is folytatódik, amíg le nem állítod.”
5. Szövegek, amelyeket ugyanebben a változtatásban át kell írni, mert ma mind a Mindig engedélyt írják le: a Súgó „Nyomvonal rögzítés” és „GPS” blokkja, a Beállítások Rögzítés lábjegyzete, a `LocationSettingsScreen`, az adatvédelmi lap „Helymeghatározás” szakasza (mindkét nyelven, és újra ki kell tenni a KLHome oldalra), az áruházi leírás hatodik bekezdése, és a review-jegyzet „Location permission” része.
6. Valódi iPhone-on végig kell vinni: Start „használat közben” engedéllyel, zárolás, 10–15 perc séta, feloldás. A nyomvonalnak folyamatosnak kell lennie, a kék jelzőnek látszania kell.

Ha a Mindig engedélyt mégis meg akarod tartani (például a rendszer ritkább emlékeztető ablakai miatt), az 1. lépés akkor is kell: „használat közben” engedéllyel is menjen a háttérrögzítés, a Mindig pedig legyen egy opcionális kapcsoló a Beállításokban, ne a Start útjában álló lap.

**Miért oldja meg:** A fő funkció a legszűkebb, leggyakrabban választott engedéllyel is teljes. A deklarált háttérmódot a funkció minden esetben használja (2.5.4), és az app nem kér több hozzáférést, mint amennyire szüksége van (5.1.1). Egy rendszerablakkal és egy saját lappal kevesebb áll a reviewer és a működő rögzítés között.

---

## Medium

### M1. Két rejtett képernyő

**Állapot (2026. október 3.): javítva. A hibanapló a Névjegy Hibanapló gombja, a rögzített pontok a Mentett útvonalak Rögzített pontok gombja (egy kijelölt útvonalnál); a hétszeres és háromszoros koppintás és a `TripleTapGate` megszűnt.**

**Hol:** [gtl/UI/TrackerModel.swift:1026-1034](gtl/UI/TrackerModel.swift#L1026-L1034) (a verziósor hétszeres koppintása megnyitja a hibanaplót), [gtl/UI/SecondaryScreens.swift:315-324](gtl/UI/SecondaryScreens.swift#L315-L324) (egy mentett útvonal háromszoros koppintása megnyitja a `gps_events` táblát).

**Mi a probléma:** Két képernyő csak titkos gesztussal érhető el. Az adatvédelmi lap leírja őket, de az app Súgója és a review-jegyzet nem. A háromszoros koppintás ráadásul ugyanazon a soron van, mint a kijelölés, tehát a kijelölés közben véletlenül is megnyílhat egy nyers adatbázistábla angol oszlopnevekkel és `gps_events` címmel.

**Miért probléma:** A 2.3.1 szerint az app nem tartalmazhat rejtett, alvó vagy nem dokumentált funkciót. Egy diagnosztikai képernyő ártalmatlan, de ha a reviewer véletlenül belefut egy nyers táblába, az befejezetlen app (2.1) benyomását is keltheti.

**Javítás:** Mindkettő legyen látható és megnevezett.

- A névjegyben a verziósor alá egy „Hibanapló” sor, sima navigációval. A hétszeres koppintás megszűnik.
- A mentett útvonalaknál a rögzített pontok táblája az alsó eszközsor egy gombjáról vagy a sor hosszú nyomásos menüjéből nyíljon („Rögzített pontok”), lokalizált címmel. A háromszoros koppintás megszűnik, így a kijelöléssel sem ütközik.
- A Súgó „Egy tárolt pont” blokkja említse meg, hol érhető el a tábla.

Ha valamiért maradnia kell a gesztusnak, a legkevesebb az, hogy a review-jegyzet leírja mindkettőt.

**Miért oldja meg:** Nincs olyan képernyő, amit a reviewer csak véletlenül vagy sehogy sem talál meg; ami az appban van, az a felületről elérhető és meg van nevezve.

### M2. A Mapsforge főszerver nem tömeges letöltésre való

**Állapot (2026. október 3.): javítva. Az alapcím `https://ftp-stud.hs-esslingen.de/Mirrors/download.mapsforge.org/maps/v5`; mind a 36 OSM-cím 200-at ad HTTPS-en, a plafon alatt. A nyilatkozat a tükröt nevezi meg, és 2026. október 3-án kikerült a KLHome-ra.**

**Hol:** [gtl/Maps/MapCatalog.swift:11](gtl/Maps/MapCatalog.swift#L11), `https://download.mapsforge.org/maps/v5`.

**Mi a probléma:** A szerver nyitóoldala a saját címe mellé ezt írja: „Mapsforge Server (not suitable for mass downloads)”, és egy tükröt ajánl helyette: a Hochschule Esslingen szerverét („fast”). Egy nyilvános app, amelynek minden felhasználója innen tölt több száz megabájtos fájlokat, pontosan az a terhelés, amit az üzemeltető nem kér.

**Miért probléma:** Az 5.2.2 szerint harmadik fél szolgáltatását csak a szolgáltatás feltételei szerint lehet használni. Ezt a reviewer ritkán ellenőrzi, ezért Medium. A valós kockázat inkább üzemeltetési: ha a szerver korlátozza vagy letiltja a forgalmat, az összes OSM-letöltés egyszerre áll le, és az a C1 hibája lesz élesben.

**Javítás:** Két lehetőség.

- A katalógus alapcíme a tükörre váltson. A nyitóoldal a tükröt `http://` sémával linkeli; ellenőrizni kell, hogy `https://`-en is kiszolgál-e. Ha csak HTTP-n megy, az ATS-kivételt igényelne, azt ne vezesd be.
- Tartósabb megoldás: a kiválasztott régiók saját tárhelyről vagy CDN-ről (az OSM-adat ODbL alatt továbbadható, a hozzárendelés megtartásával).

Bármelyiket választod, az adatvédelmi lap „Offline térképletöltés” szakaszában a kiszolgáló nevét át kell írni, mert az ma név szerint a `download.mapsforge.org`-ot említi.

**Miért oldja meg:** A letöltés olyan kiszolgálóról megy, amelyik ezt a forgalmat vállalja, és a nyilatkozat ugyanazt a kiszolgálót nevezi meg.

### M3. A HUD és az üres chip takarja az Apple térkép logóját és a Legal linket

**Állapot (2026. október 3.): kód kész, eszközteszt hátra. Az online `Map` alsó `safeAreaPadding`-je az alsó vezérlők mért magasságát követi, a felirat-chip online módban nincs a nézetfában. Szimulátorban, naplózás közben, nyitott sebességskálával a logó és a Legal szabad.**

**Hol:** [gtl/UI/MapViews.swift:33-51](gtl/UI/MapViews.swift#L33-L51) (az alsó sor: bal oldalon a HUD, jobb oldalon a gomboszlop és a felirat-chip, 10 pontos margóval), [gtl/UI/MapViews.swift:43-47](gtl/UI/MapViews.swift#L43-L47) (a chip online módban üres szöveggel is megjelenik), [gtl/UI/MapViews.swift:465-496](gtl/UI/MapViews.swift#L465-L496) (a `Map` nézet, tartalommargó nélkül).

**Mi a probléma:** Az online Apple térkép a bal alsó sarokba az Apple Maps logót, a jobb alsó sarokba a „Legal” linket rajzolja. Az átfedő réteg alsó sora pontosan ezt a két sarkot foglalja el. Online módban a jobb alsó sarokban ráadásul egy üres, áttetsző téglalap ül a Legal link fölött (a korábbi review L4 pontja, nincs javítva).

**Miért probléma:** A MapKit használati feltételei szerint az Apple logót és a jogi hivatkozást nem lehet eltakarni. Az 5.2.1 a harmadik fél jogainak tiszteletben tartását kéri. Egy navigációs kategóriájú appnál a reviewer a térképet biztosan megnézi.

**Javítás:**

- A `Map` kapjon alsó tartalommargót (`.safeAreaPadding(.bottom, …)` vagy `.contentMargins`), akkorát, amekkora az átfedő sor magassága. A MapKit ekkor a logót és a Legal linket a margó fölé tolja.
- A felirat-chip csak akkor legyen a nézetfában, ha a szövege nem üres (offline mód).

**Miért oldja meg:** Online módban az Apple jelölései láthatók és koppinthatók maradnak, offline módban pedig a saját OSM- vagy Turistautak-felirat áll a helyükön.

### M4. iPad kompatibilitási mód és iOS 27 nincs letesztelve

**Állapot (2026. október 3.): kód kész, eszközteszt hátra. Naplózás közbeni gyenge GPS a Térkép fülön is látszik (`poorGpsNotice`). Az `UIRequiredDeviceCapabilities` (`gps`, `location-services`) kizárja a GPS nélküli, csak Wi-Fi-s iPadeket. A mobilhálózatos iPad és az iOS 27 tesztkör az `appstore-upload-todo-hu.md` 7. lépésében.**

**Hol:** `TARGETED_DEVICE_FAMILY = 1`, álló tájolás, `UIRequiresFullScreen = YES` a [gtl.xcodeproj/project.pbxproj](gtl.xcodeproj/project.pbxproj) fájlban.

**Mi a probléma:** A csak iPhone-ra készült appot az Apple iPaden is futtatja, kompatibilitási módban, és a review gyakran iPaden történik. A kód több ponton iPhone-hardvert feltételez: a csak Wi-Fi-s iPadben nincs GPS (a fix pontatlan, a rögzítés a pontossági szűrőn elakadhat, a GPS fül tartósan „Várakozás a GPS-re” szöveget mutat), egyes iPadekben nincs barométer. A barométert a kód ellenőrzi (`altimeterAvailable`), ez rendben van. A projekt Xcode 27-tel épül, tehát a legfrissebb rendszeren is futnia kell.

**Miért probléma:** A 2.1 alatt az összeomlás vagy a használhatatlan elrendezés iPaden ugyanúgy elutasítás, mint iPhone-on. Ezt kódolvasással nem lehet kizárni.

**Javítás (tesztlépések, nem kódváltoztatás):**

1. Futtasd az appot egy iPad szimulátoron és lehetőleg egy valódi iPaden: nyilatkozat, mind a négy fül, minden menüpont, megosztás (GPX és KMZ), letöltés, Start és Stop.
2. Futtasd iOS 27-en valódi iPhone-on, tiszta telepítéssel (az appot előbb törölve).
3. Ha csak Wi-Fi-s iPaden a Start után sosem jön elfogadott pont, a `poorGps` állapot a Térkép fülön is legyen látható, ne csak a GPS fülön.
4. Külső TestFlight-kör legalább egy olyan tesztelővel, aki nem te vagy.

**Miért oldja meg:** A reviewer bármelyik eszközén ugyanazt a működő folyamatot látja, amit te a sajátodon.

---

## Low

### L1. Az adatvédelmi címke és a nyilatkozat mást sugall

**Állapot (2026. október 3.): javítva. Üres `NSPrivacyCollectedDataTypes`, a Connect-válasz Data Not Collected.**

**Hol:** [gtl/PrivacyInfo.xcprivacy:9-23](gtl/PrivacyInfo.xcprivacy#L9-L23), [appstore-upload-todo-hu.md](appstore-upload-todo-hu.md) 12. lépés.

**Mi a probléma:** A manifest és a tervezett App Privacy válasz szerint az app pontos helyet **gyűjt**. Az Apple meghatározásában a „gyűjtés” azt jelenti, hogy az adat elhagyja a készüléket, és a fejlesztő vagy partnere a kérés kiszolgálásánál tovább hozzáfér. A GTL-nél a nyomvonal a telefonon marad, a MapKit-kérések pedig az Apple saját szolgáltatásába mennek. A nyilatkozat ennek megfelelően azt írja, hogy a fejlesztőhöz semmi nem kerül.

**Miért probléma:** A túldeklarálás miatt nem szoktak elutasítani, de a listaoldalon a „Data Not Linked to You: Precise Location” sor ellentmond a „nincs szerver, semmit nem töltünk fel” üzenetnek, és egy figyelmes reviewer rákérdezhet (5.1.2).

**Javítás:** Döntsd el, és legyen következetes. Az Apple definíciója szerint a pontos válasz a „Data Not Collected”: üres `NSPrivacyCollectedDataTypes` tömb, és a Connectben „nem gyűjtünk adatot”. A mostani, óvatosabb válasz is elfogadható; akkor a nyilatkozat összefoglalójába kerüljön egy mondat arról, hogy az áruházi címke a készüléken tárolt helyadatra utal.

**Miért oldja meg:** A manifest, a Connect-űrlap és a nyilatkozat ugyanazt állítja.

### L2. A Start/Stop és a mértékegységek nincsenek magyarul

**Állapot (2026. október 3.): javítva. Indítás / Leállítás, Metrikus / Angolszász, Távolság / Te; a súgó ugyanezt a két szót használja.**

**Hol:** [gtl/UI/TrackerTabs.swift:78](gtl/UI/TrackerTabs.swift#L78) (`L10n.text("Stop", "Stop")`, `L10n.text("Start", "Start")`), [gtl/UI/SecondaryScreens.swift:110-111](gtl/UI/SecondaryScreens.swift#L110-L111) („Metric”, „Imperial”), [gtl/UI/MapViews.swift:485](gtl/UI/MapViews.swift#L485) és [579](gtl/UI/MapViews.swift#L579) („Distance”, „You” jelölőnevek).

**Mi a probléma:** A fő gomb magyar rendszeren is „Start” és „Stop”, miközben a Súgó „Indít”, „Indítás”, „Leállít” és „Stop” szavakat használ vegyesen. A korábbi review L6 és L9 pontja részben nincs javítva.

**Miért probléma:** 4.0 alatti minőségi megjegyzés. Az áruház magyar lokalizációt hirdet, a fő gomb pedig angol.

**Javítás:** „Indítás” / „Leállítás”, „Metrikus” / „Angolszász”, és a Súgó mindenhol ugyanezt a két szót használja. A gomb 110 pontos szélességébe a „Leállítás” belefér, de dinamikus betűméretnél ellenőrizd.

**Miért oldja meg:** A magyar felület egységes, és a súgó ugyanazt a szót mondja, ami a gombon áll.

### L3. A névjegy készüléknév-sora mindig „iPhone”

**Állapot (2026. október 3.): javítva. A névjegy a típust és a rendszerverziót mutatja (`UIDevice.current.model`, `systemName`, `systemVersion`).**

**Hol:** [gtl/UI/SecondaryScreens.swift:721](gtl/UI/SecondaryScreens.swift#L721).

**Mi a probléma:** iOS 16 óta a `UIDevice.current.name` külön entitlement nélkül az általános típusnevet adja vissza. A korábbi review L3 pontja, nincs javítva.

**Miért probléma:** A sor azt sugallja, hogy az app olvassa a felhasználó által adott készüléknevet. Ez személyes adat lenne, amiről a nyilatkozat nem szól. Valójában nem olvassa, de a látszat felesleges kérdést vet fel.

**Javítás:** A sor törlése, vagy `UIDevice.current.model` és a rendszerverzió kiírása (támogatási kéréseknél ez hasznosabb is).

**Miért oldja meg:** A névjegy nem ígér olyan adatot, amihez az appnak nincs hozzáférése.

### L4. „EU” előtag nem EU-tag országokon

**Állapot (2026. október 3.): javítva. Nincs „EU” előtag, kontinens-csoportok, lokalizált országnevek; Anglia, Skócia, Wales és az USA-tagállamok külön névvel.**

**Hol:** [gtl/Maps/MapCatalog.swift:14-41](gtl/Maps/MapCatalog.swift#L14-L41).

**Mi a probléma:** A lista „EU England”, „EU Scotland”, „EU Wales”, „EU Switzerland”, „EU Norway”, „EU Ukraine”, „EU Serbia” feliratot mutat. Ezek az országok nem tagjai az Európai Uniónak; az előtag nyilván a kontinenst jelenti.

**Miért probléma:** Pontatlan felirat (2.3), és politikailag érzékeny lehet. Elutasítás nem valószínű.

**Javítás:** Az előtag elhagyása, és a lista csoportosítása kontinens szerint (`Section("Europe")`, …), lokalizált országnevekkel (`Locale.current.localizedString(forRegionCode:)` a már meglévő `countryCode` mezőből).

**Miért oldja meg:** A felirat azt mondja, amit jelent, és magyar rendszeren az országnevek is magyarul jelennek meg.

### L5. Hiányzó `AccentColor`, `CFBundleName` = `gtl`

**Állapot (2026. október 3.): javítva. `AccentColor.colorset` (#1F8A80), `CFBundleName` = GPS Track Logger mindkét nyelven.**

**Hol:** `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor` a [gtl.xcodeproj/project.pbxproj](gtl.xcodeproj/project.pbxproj) 342. és 381. sorában; [gtl/InfoPlist.xcstrings:21-31](gtl/InfoPlist.xcstrings#L21-L31).

**Mi a probléma:** A Release build egyetlen figyelmeztetése: „Accent color 'AccentColor' is not present in any asset catalogs.” A `CFBundleName` értéke `gtl`, magyar pár nélkül. A korábbi review L7 és L8 pontja, nincs javítva.

**Miért probléma:** A review-t nem állítja meg. Egyes rendszerfelületek (például a Beállítások és a megosztólap) a bundle nevet mutathatják.

**Javítás:** Egy `AccentColor.colorset` a `#1F8A80` színnel (vagy a build beállítás törlése), és a `CFBundleName` legyen „GPS Track Logger”.

**Miért oldja meg:** A build figyelmeztetés nélkül fordul, és a rendszer mindenhol a termék nevét mutatja.

---

## NON DECLINE

Ezek miatt nem dobják vissza az appot. Hibák, gyengeségek vagy olyan beküldési akadályok, amelyeket a review előtt érdemes rendezni.

### N1. NON DECLINE — A háttérletöltés az app újraindítása után elveszik

**Állapot (2026. október 3.): javítva. A háttér-`URLSession` az induláskor jön létre, és `getAllTasks`-szal visszacsatlakozik.**

**Hol:** [gtl/UI/GtlApp.swift:21-29](gtl/UI/GtlApp.swift#L21-L29), [gtl/Maps/MapDownloader.swift:69-76](gtl/Maps/MapDownloader.swift#L69-L76).

**Mi a probléma:** A `URLSession` háttérkonfigurációval, `lazy` tulajdonságként jön létre, tehát csak az első `start` híváskor. Ha a rendszer letöltés közben kilövi az appot, majd a letöltés végén a háttérben újraindítja, az `AppDelegate` eltárolja a `completionHandler`-t, de a munkamenetet ugyanazzal az azonosítóval senki nem hozza létre újra. A delegált hívások nem érkeznek meg, a letöltött fájl nem kerül a helyére, a `completionHandler` nem hívódik meg.

**Miért probléma:** Egy 1,6 GB-os letöltés a felhasználó szemében nyom nélkül eltűnik, a sávszélesség elfogyott. A reviewer ezt aligha látja, mert a kis fájlok az app futása közben végeznek.

**Javítás:** A munkamenet az app indulásakor jöjjön létre (a `MapDownloader` `init`-jében vagy a `TrackerModel.init` végén egy `downloader.resume()` hívással), ne az első letöltésnél.

**Miért oldja meg:** Az újraindított app azonnal visszacsatlakozik a futó vagy befejezett háttérfeladathoz, a fájl a helyére kerül.

### N2. NON DECLINE — A letöltés nem ellenőrzi a HTTP-státuszt

**Állapot (2026. október 3.): javítva. Nem 2xx válasz nem kerül a térképkönyvtárba, „A letöltés nem sikerült.” üzenet; olvashatatlan OSM-fájl törlődik. Teszt: `testDownloadAcceptsOnlySuccessStatus`.**

**Hol:** [gtl/Maps/MapDownloader.swift:121-133](gtl/Maps/MapDownloader.swift#L121-L133).

**Mi a probléma:** A `didFinishDownloadingTo` bármilyen választ térképfájlként kezel. Ha a HEAD kérés és a letöltés között a szerver hibát ad (404, 503 HTML-oldallal), a hibaoldal `.map` néven a térképkönyvtárba kerül. Az `OsmMapFile.isReadable` kiszűri, de a felhasználó nem kap hibaüzenetet, a folyamatjelző egyszerűen eltűnik, a fájl pedig ott marad.

**Javítás:** A `downloadTask.response` státuszának ellenőrzése; 2xx-en kívül `onFailed` lokalizált üzenettel, és az ideiglenes fájl törlése. A `finishDownload` végén is: ha a fájl nem olvasható, törlés és hibaüzenet.

**Miért oldja meg:** A sikertelen letöltés látható hibát ad, és nem hagy szemetet a lemezen.

### N3. NON DECLINE — Az export hibája csendben marad

**Állapot (2026. október 3.): javítva. `do/catch`, hibánál `ErrorLogStore` és „A fájl mentése nem sikerült.”, Megosztás gomb nélkül.**

**Hol:** [gtl/UI/TrackerModel.swift:537-558](gtl/UI/TrackerModel.swift#L537-L558).

**Mi a probléma:** A fájlírás `try?`-val megy, utána a kód mindenképp beállítja a `pendingShare` címet, és kiírja, hogy „Mentve”. Ha az írás nem sikerült (tele a lemez), a megosztólap egy nem létező fájlt kap.

**Javítás:** `do / catch`, hiba esetén `ErrorLogStore.record` és lokalizált hibaüzenet a „Mentve” helyett.

**Miért oldja meg:** A felhasználó csak akkor látja a sikerüzenetet, ha a fájl tényleg létezik.

### N4. NON DECLINE — Ha az adatbázis nem nyílik meg, a rögzítés látszólag fut

**Állapot (2026. október 3.): javítva. Adatbázis nélkül a gomb Indítás marad, figyelmeztetés jelenik meg, és a hibanapló rögzíti. Teszt: `testLoggingStartsOnlyWithAnOpenDatabaseAndASession`.**

**Hol:** [gtl/UI/TrackerModel.swift:182](gtl/UI/TrackerModel.swift#L182) (`database = try? TrackDatabase()`), [gtl/UI/TrackerModel.swift:1086-1095](gtl/UI/TrackerModel.swift#L1086-L1095).

**Mi a probléma:** Ha a `TrackDatabase` inicializálása hibát dob, a `database` `nil`. A `beginSession` ekkor nem dob hibát (`database?.startSession` értéke `nil`), a `logging` igaz lesz, a gomb „Stop”-ra vált, de a `sessionId` `nil`, tehát egyetlen pont sem íródik.

**Javítás:** Ha a `database` vagy a visszakapott azonosító `nil`, a munkamenet ne induljon, és jelenjen meg hibaüzenet. Az inicializálási hibát az `ErrorLogStore` rögzítse.

**Miért oldja meg:** A „rögzítés fut” állapot mindig azt jelenti, hogy a pontok tényleg lemezre kerülnek.

### N5. NON DECLINE — Az első Start csak engedélyt kér, rögzítést nem indít

**Állapot (2026. október 3.): javítva. `pendingStart`: az engedély megadása után a rögzítés második koppintás nélkül indul. Teszt: `testPendingStartResumesAfterGrant`.**

**Hol:** [gtl/UI/TrackerModel.swift:399-400](gtl/UI/TrackerModel.swift#L399-L400).

**Mi a probléma:** `.notDetermined` állapotban a Start megnyitja a rendszerablakot, de az engedély megadása után nem indul el a munkamenet; a felhasználónak másodszor is meg kell nyomnia. A gyakorlatban ez ritka, mert a Térkép fül megnyitása (`startWatching`) már az elfogadó képernyő után kéri az engedélyt. Akkor fordul elő, ha a felhasználó az első ablakot „Egyszer engedélyezem”-mel zárja, vagy más fülről indít.

**Javítás:** Egy `pendingStart` jelző, amit az `onAuthorization` visszahívás felold: ha az engedély megjött, folytatja a `continueAfterLocationChoice` utat.

**Miért oldja meg:** Egy koppintás, egy engedély, és a rögzítés megy.

### N6. NON DECLINE — Az áruházi név valószínűleg foglalt

**Állapot (2026. október 3.): javítva (dokumentálva). A név marad; a 2026-10-03-i keresés és a tartalék (`GTL GPS Track Logger`) az `appstore-upload-todo-hu.md` 10. lépésében.**

**Hol:** [appstore-upload-todo-hu.md](appstore-upload-todo-hu.md) 10. lépés.

**Mi a probléma:** A „GPS Track Logger” általános kifejezés, az App Store-ban az appnevek egyediek. Jó eséllyel a Connect a rekord létrehozásakor foglaltnak jelzi. Ez nem elutasítás, hanem a beküldés előtti akadály.

**Javítás:** Legyen kéznél tartaléknév (például „GTL – GPS Track Logger”, legfeljebb 30 karakter). A kezdőképernyő neve (`CFBundleDisplayName`) ettől független, maradhat. Ha a név változik, az adatvédelmi lap és a képernyőképek marketingfelirata is kövesse.

**Miért oldja meg:** A rekord létrehozása nem akad el az utolsó napon.

### N7. NON DECLINE — Akkumulátor-figyelmeztetés a leírásban

**Állapot (2026. október 3.): javítva. Az akkumulátor-mondat mindkét nyelvű leírás végén.**

**Mi a probléma:** A háttérben futó GPS-t használó appoknál bevett (és a régebbi irányelvben előírt) mondat hiányzik az áruházi leírásból.

**Javítás:** A leírás végére mindkét nyelven: „Continued use of GPS running in the background can dramatically decrease battery life.” / „A háttérben folyamatosan futó GPS jelentősen csökkentheti az akkumulátor üzemidejét.”

**Miért oldja meg:** Megelőz egy metaadat-megjegyzést, és a felhasználónak is tisztességes.

### N8. NON DECLINE — Apróságok

**Állapot (2026. október 3.): kód kész, eszközteszt hátra. `PreciseRoute` `manual` állapotú; a Google Fonts kikerült; a `private-policy` fájlnév marad. Hátra: magyar rendszeren ellenőrizni a pontos hely ablakának szövegét.**

- A `PreciseRoute` kulcs az [gtl/InfoPlist.xcstrings](gtl/InfoPlist.xcstrings) fájlban `stale` állapotú. Valódi eszközön, magyar rendszeren ellenőrizd, hogy az ideiglenes pontos hely ablakában a magyar indoklás jelenik-e meg.
- Az adatvédelmi lap fájlneve `gtl-ios-private-policy.html` („private”, nem „privacy”). Működik, de a cím már bele van égetve a binárisba; ha javítod, a régi cím maradjon élő átirányításként.
- Az adatvédelmi lap Google Fonts betűtípust tölt be. Ez a weblap látogatójának IP-címét a Google-nek adja; a nyilatkozat erről nem szól. Rendszerbetűtípussal ez megszűnik.
- A korábbi [gtl-ios-review-hu.md](gtl-ios-review-hu.md) L3, L4, L6, L7, L8 pontja „nincs javítva” állapotú; ezek itt az L2, L3, L5 és M3 pontban szerepelnek. Az L9 fele (a mentett útvonal típusneve) javítva van, a Start/Stop fele nincs. Az L5 (pixeles ikon) megítélése ízlés kérdése; a technikai feltételek teljesülnek.
- A `sessionName` és az export mappa neve (`Exports`) angol; a Súgó ezt így is írja le, következetes.

---

## Ami ezen az átnézésen megfelel

Ezekhez a review miatt nem kell nyúlni.

- A Release build hiba nélkül fordul Xcode 27-tel. A kódban nincs `fatalError`, `try!`, kényszerített típuskonverzió vagy `exit()` hívás.
- Az adatvédelmi lap él, iOS-tartalmú, kétnyelvű, és egyezik a repóban lévő forrással. Elérhető az első képernyőről, a Beállításokból, a Súgóból és a névjegyből.
- A privacy manifest a három használt Required Reason API-t deklarálja (UserDefaults `CA92.1`, fájlidő `C617.1`, lemezhely `E174.1`). Más ilyen API-hívást nem találtam. A MapLibre saját manifestet hoz.
- Nincs fiók, tehát nincs demo fiók és fióktörlés kötelezettség. Nincs vásárlás, hirdetés, követés, ATT-ablak, harmadik fél bejelentkezés.
- Az engedélyszövegek konkrétak és kétnyelvűek. A mozgásérzékelő indoka megvan.
- Az egyetlen háttérmód a `location`, és a kód használja.
- `ITSAppUsesNonExemptEncryption` = hamis; minden hálózati cím HTTPS.
- Az ikon 1024×1024, alfa nélkül. Van indítóképernyő.
- Az OSM-hozzárendelés a térképen és a névjegyben, a Turistautak-hivatkozás a térképen, a névjegyben és a Súgóban, a MapLibre licence a névjegyben van. A MapLibre logó látható.
- Az Elutasítom gomb nem lép ki az appból.
- A mobilhálózati letöltés előtt megerősítés és méret jelenik meg; a szabad hely ellenőrzése a valós fájlméretre fut.
- A kódban és a felületen nincs más platform (Android, Google Play) említése.

---

## Javasolt sorrend

1. **C1** — a katalógus címei és a méretplafon, a HEAD-teszttel. Kis munka, nagy kockázatot vesz le.
2. **H2** — a háttérrögzítés „használat közben” engedéllyel, a Mindig kérés kivezetése, és az összes érintett szöveg (Súgó, nyilatkozat, leírás, review-jegyzet). Ez a legnagyobb változtatás, és valódi eszközös tesztet igényel.
3. **H1** — a megtagadott hely visszajelzése minden fülön. A H2 után érdemes, mert az leegyszerűsíti az engedély-állapotokat.
4. **M3**, **M1** — térképmargó és üres chip; a két rejtett képernyő láthatóvá tétele.
5. **L2–L5** és az **N1–N5** hibák.
6. **M2** — a letöltési kiszolgáló eldöntése, a nyilatkozat frissítése és újbóli közzététele.
7. **M4** — tesztkör iPaden és iOS 27-en, külső TestFlight-tesztelővel.
8. **C2** — a képernyőképek legvégül, a végleges felületről, mindkét nyelven; az `appstore-upload-todo-hu.md` 15. és 17. lépésének frissítése.
9. Build szám emelése, archive, Validate App, feltöltés.
