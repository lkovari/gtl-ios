# Lehetséges összeomlás naplózás közben, MapKit, Run/Hike

A leírt hatás: naplózás közben a kijelző kialszik, feloldáskor egy pillanatra megjelenik a felület, majd az app kilép, és sehol nincs nyoma, miért.

Ez nem egy elkapott Swift-hiba képe. A folyamat vagy már a zárolás alatt meghalt, és a rendszer csak az utolsó képet mutatja, vagy feloldáskor egy képkockát még kirajzol, aztán jelölés nélkül kilövi. Mindkét esetben a saját hibanapló üres marad.

Az alapértelmezett fül a térkép. A Run/Hike sűrű pontot ír, a kamera döntve követ, az online térkép pedig mindig valós domborzattal rajzol. A képernyő kikapcsolása közben ez a kombináció tovább futhat.

A százalék annak a becslése, hogy ebben a leírt esetben az adott pont volt a kilépés közvetlen oka. Nem mért statisztika: a kód és a tünet illeszkedéséből jön. Együtt 100%. A 2. és az 5. gyakran az 1. belsejében fut; ha külön számoljuk őket, az 1. a maradék jetsam, a 2. a vonalak miatti jetsam.

| # | Közvetlen ok | Esély |
| --- | --- | --- |
| 1 | Memóriaölés, a döntött MapKit a sötét kijelző alatt tovább fut | 40% |
| 2 | Ugyanez a jetsam, de a színes vonalak sorszámos újraépítése tölti a memóriát | 22% |
| 3 | MapKit / Metal összeomlás feloldáskor | 16% |
| 4 | Főszál-watchdog feloldáskor | 9% |
| 5 | Az iránytű 1 m/s alatt megforgatja a kamerát, és ez indítja az ölés | 7% |
| 6 | A térkép fül nem volt nyitva, a főszál és a pontlista nőtt MapKit nélkül | 4% |
| 7 | SQLite-írás zárolt telefonon | 1% |
| 8 | Futó térképletöltés a naplózás mellett | 1% |
| 9 | Az app saját maga kilép | 0% |

## Miért nincs nyoma

Az alkalmazás hibanaplója (`ErrorLogStore`) két dolgot ír fel:

- a kódban explicit elkapott hibákat (például adatbázis-beszúrás),
- az Objective-C `NSException` kivételeket, egy `NSSetUncaughtExceptionHandler` hookon keresztül.

Nem látja a következőket, és ezek pont ezt a tünetet adják:

- `SIGKILL`. A memória miatti jetsam így öl. Nincs kivétel, nincs app-crash fájl, csak egy `JetsamEvent` a rendszer analitikai naplóiban.
- `EXC_BAD_ACCESS` a MapKit / VectorKit / Metal rétegben. Swift jel, nem `NSException`.
- watchdog (`0x8badf00d`), ha feloldáskor a főszál túl sokáig dolgozik. Ennek van rendszer-crash naplója, de az app saját `errors.log` fájljába nem kerül.

A hook ráadásul a kivétel közben fájlba ír. Ha a folyamatot közben kilövik, a sor ki sem kerül a lemezre.

Ahol érdemes keresni, ha a telefon még megvan: Beállítások → Adatvédelem és biztonság → Analitika és fejlesztések → Analitikai adatok. A `JetsamEvent` memóriaölés. A `gtl` vagy `GPS Track Logger` nevű `.ips` valódi crash. Ha egyik sincs, a jetsam a valószínűbb, mert azt a rendszer nem mindig az app neve alatt mutatja.

Ellenőrzés az adatbázisban: ha az utolsó sessionnek nincs leállítási ideje, a `stopLogging()` nem futott le. A folyamat halt meg, nem a felhasználó állította le.

## 1. Memóriaölés zárolt kijelzőn, a MapKit tovább él — 40%

Ez illik a tünetre a legjobban: nincs crash trace, feloldáskor egy pillanatra a régi felület, aztán a kezdőképernyő.

A Run/Hike alapértékei (`UsageType.RUNNER` és `WALKING_HIKE`):

- sűrűség: minden fix (`EVERY_FIX`), minimum távolság gyalogosnál 0,5 m, minimum idő 500 ms,
- simítás ki, vonalsimplifikálás ki, tehát minden elfogadott pont a térképre kerül,
- a sebességsávok szűkek (futásnál 1 / 1,6 / 2,2 / 3 / 4 m/s), egy túra sok rövid, eltérő színű szakaszt gyárt,
- a helyaktivitás `.fitness`.

Az online térkép stílusa mindig valós domborzat: standard, műhold és hibrid egyaránt (`elevation: .realistic`). Naplózáskor a kamera kb. 52 fokos döntéssel indul, és menetirányba fordul. A döntött, domborzatos MapKit a legnehezebb mód: terepháló, csempék, GPU-textúrák.

A képernyő magától kialszik, ha a „képernyő bekapcsolva naplózás közben” ki van kapcsolva (ez az alap), és a Helyzet Mindig engedélyezett. Ilyenkor az idle timer bekapcsolva marad. A `CLBackgroundActivitySession` viszont ébren tartja a folyamatot, `allowsBackgroundLocationUpdates` és `pausesLocationUpdatesAutomatically = false` mellett, `kCLLocationAccuracyBest` és nulla distance filterrel.

Nincs `scenePhase`, nincs háttérbe lépés kezelés, ami a térképet megállítaná. A térkép fül alapból nyitva van, és a `switch` csak fülváltáskor dobja el a `Map` nézetet. Zárolás alatt, ha a térkép volt elöl:

- minden helyzetfrissítés `latitude` / `longitude` változást ír,
- az `OnlineMap` erre, a pontszámra és a `travelDegrees` változásra is `follow()`-t hív,
- a `follow()` új `MapCameraPosition`-t ad a döntött kamerának.

A folyamat a sötét kijelző alatt is CPU-t és GPU-memóriát eszik. Az iOS a háttérben futó, nagy memóriájú appot jetsammal öli, jelzés nélkül. Feloldáskor a rendszer az utolsó pillanatképet mutatja, észreveszi, hogy a folyamat nincs meg, és kilép a kezdőképernyőre.

A Run/Hike ezt jobban kiváltja, mint az autó vagy a motor. 1 m/s alatt a course helyett az iránytű forgatja a kamerát (`headingFilter` 2 fok, a kamera 5 fokonként ugrik). Túrán, zsebben, lassú emelkedőn az iránytű zajos, a döntött domborzat folyamatosan újrarajzol. A szűk sebességsávok miatt a vonal gyakran új szakaszokra esik szét.

## 2. A színes vonalak újraépítése szétfeszíti a MapKitet — 22%

Ugyanahhoz a memóriaöléshez vezető, Run/Hike-specifikus mechanizmus. Külön szerepel, mert önmagában is elég egy hosszú túrán.

Minden elfogadott pontra a főszálon lefut:

- a teljes pontlista bejárása és a sebesség szerint legfeljebb 300 szakaszra vágása (`rebuildSpeedRuns`),
- a teljes szintmetszet újragenerálása, majd 200 pontra ritkítása,
- a statisztika újraszámolása a növekvő `samples` tömbből.

A SwiftUI `Map` a szakaszokat így rajzolja: `ForEach(..., id: \.offset)`. Az azonosító a sorszám. Ha egy új színű szakasz beszúródik, vagy a 300-as plafon miatt két szakasz összeolvad, a későbbi sorszámok mind elcsúsznak. A MapKit a vonalak nagy részét eldobja és újra létrehozza, nem a végét toldja meg.

Futásnál és túránál a tempó a sávhatárok körül ingadozik, ezért ez gyakran megtörténik. Műholdas vagy hibrid rétegen, 52 fokos döntéssel, a csempe- és domborzat-gyorsítótár mellé több száz vonalobjektum születik újra. Ez ismert MapKit-memóriaszivárgási minta, és órák alatt jetsamot ad, nyom nélkül.

A még el nem fogadott, de 3 m-nél távolabbi helyzet külön `liveTail` vonalat is frissít, tehát a térkép tartalma akkor is újrarajzolódik, ha a pont még nem került a trackbe.

## 3. MapKit / Metal összeomlás feloldáskor — 16%

Ha a folyamat a zárolás alatt még élt, és a felület feloldáskor ténylegesen megmozdult (nem csak állókép volt), majd azonnal kilépett, ez a következő legvalószínűbb ok.

A GPU a zároláskor elengedi a textúrákat. Feloldáskor a SwiftUI `Map` visszaállítja a valós domborzatot, és ugyanakkor a sorban álló hely- és irányfrissítések új kamerát tolnak be (`pitch` 52, változó heading). A VectorKit ilyenkor `EXC_BAD_ACCESS`-szel szokott meghalni, gyakran `VK` / `MTL` keretekkel, az app kódja nélkül.

Ezt az `NSSetUncaughtExceptionHandler` nem írja a hibanaplóba. Crash report csak akkor van, ha az analitikai `.ips` megmaradt. Ha az felhasználó csak az app hibanaplóját nézte (a névjegy verziósorára hét koppintás), az üres.

A kamera-visszaírás szűkíti az ablakot. Az `onMapCameraChange` minden kameramozgásra `model.mapHeading`-et ír, a `follow()` pedig kamerát és szintén `mapHeading`-et. A pozíciójel forgatása mindkettőt olvassa. Feloldáskor, amikor a MapKit egyszerre több kameraváltozást küld, ez a főszálon egymásba érő SwiftUI-frissítés. Nem biztos, hogy végtelen ciklus (az 5 fokos heading-lépcső és az `applyingFollow` zászló fogja), de a feléledő térképnél elég egy rossz Metal-állapot.

## 4. Főszál-watchdog a felébresztéskor — 9%

A helydelegate nem a főszálon fut, és minden köteget egy `Task { @MainActor in ... }` sorba tesz. Ha a főszál a térképpel foglalt, a feladatok gyűlnek. Feloldáskor egyszerre érkezhet:

- a zárolás alatt összegyűlt GPS-pontok,
- az iránytű,
- a 10 Hz-es motion és a barométer, mind a fő soron (`CMMotionManager` / `CMAltimeter` → `.main`),
- a teljes track újraépítése és a MapKit domborzat helyreállítása.

Ha ez a scene aktívvá válásakor tovább tart, mint a rendszer engedélyezi, az iOS watchdoggal kilövi az appot. A felület egy pillanatra látszik, aztán eltűnik.

Ennek van rendszer-crash naplója (`0x8badf00d`), ezért a „sehol nincs nyoma” miatt a jetsam mögé kerül. Az app saját naplójában ettől függetlenül nincs nyoma.

A motion önmagában nem crash. Run/Hike közben viszont, amíg a háttérhelyzet ébren tartja az appot, másodpercenként tíz főszálas callback fut akkor is, ha a kijelző sötét. Ez emeli a CPU-t, rontja a jetsam-helyezést, és feloldáskor a többi munkával együtt dugítja el a főszálat.

## 5. Iránytűvezérelt kamera a lassú szakaszon — 7%

1 m/s felett a GPS course a kamera iránya, az stabil. Alatta az iránytű. A Run/Hike szünetküszöbe 0,25 m/s, tehát egy lassú ösvényen az app még „mozog”, de a kamera már az iránytűt követi. Zsebben vagy kézben tartott telefonon a heading ugrál, a `follow()` 5 fokonként új `MapCamera`-t ad, döntött domborzattal.

Ez ritkán öl azonnal. Hosszú túrán, nyitott térkép füllel, ez a folyamatos újrarajzolás táplálja az 1. és a 3. pontot. Autónál és motornál ugyanez a kód szinte mindig a course-t használja, ezért ott a hatás gyengébb.

## 6. A térkép akkor is frissül, ha a fül nem a térkép — 4%

Ha a felhasználó GPS, útvonal vagy iránytű fülön zárolt, az `OnlineMap` nincs a fában (`switch` a fülön). A jetsam és a Metal-crash esélye kisebb.

Ilyenkor is fut a főszálon a pontfelvétel, a vonalújraépítés, a motion és az adatbázis-írás, és a `CLBackgroundActivitySession` nem engedi aludni a folyamatot. Egy többórás, minden fixet rögzítő túra memóriája ettől még nő (`trackPoints`, `samples`, a láncolt író `Task`), de MapKit nélkül lassabban éri el a jetsamot. Ha a térkép fül volt nyitva, ez a pont nem az elsődleges ok, csak ráerősít.

## 7. Adatbázis-írás a háttérben — 1%

A pontok egy láncolt `Task`-ban kerülnek SQLite-ba (WAL). A beszúrás hibáját az `ErrorLogStore` felírja (`track.insert`). Egy ilyen hiba nem öli meg a folyamatot, és lenne nyoma a hibanaplóban.

A fájlok alapértelmezett védelme `CompleteUntilFirstUserAuthentication`: az első feloldás után a zárolás nem teszi olvashatatlanná őket. `NSFileProtectionComplete` nincs beállítva. Az írás zárolt telefonon ezért nem magyarázza a néma kilépést.

Ha az írólánc feloldáskor a fő actorral versenyez, az a 4. ponthoz ad késést, nem külön crash.

## 8. Letöltés háttér-sessionje — 1%

A `GtlAppDelegate` csak a térképletöltés `URLSession` completion handlerét tárolja. Egy futó, nagy OSM- vagy Turistautak-letöltés plusz a MapKit együtt memóriaölést okozhat, de a leírt eset a naplózáshoz kötött, és a letöltés hibája a felületen és nem egy néma kilépésben jelenne meg. Csak akkor ide vág, ha a zárolás pillanatában letöltés is futott.

## 9. Amit a kód biztosan nem csinál — 0%

Nincs `fatalError`, `precondition`, `exit` vagy szándékos megszakítás a naplózás útvonalán. Az app nem lép ki magától. A disclaimer, a beállítások és a súgó nem futnak a zárolás–feloldás határán.

A „csak az app használata közben” engedély nem tartja ébren a folyamatot. Zároláskor az új pontok megállnak, a kék jelző nem marad, és a felület alatt figyelmeztetés van. Ilyenkor a jetsam csak a már lefoglalt, piszkos MapKit-memória miatt lehetséges, nem azért, mert a kamera a sötétben tovább követ. Ha a Helyzet Mindig volt, az 1. pont az erősebb.

## Mi dönti el, melyik volt

| Megfigyelés | Valószínű ok |
| --- | --- |
| Üres app-hibanapló, nincs `gtl-*.ips`, van vagy lehet `JetsamEvent` | 1, táplálja a 2 és az 5 |
| Az utolsó session `stoppedAt` üres | a folyamat halt meg, nem a Stop |
| Térkép fül, standard / műhold / hibrid, döntött követés | 1 vagy 3 |
| Műhold vagy hibrid, hosszú túra, sok színváltás a vonalon | 2, aztán jetsam |
| Van `.ips`, a keret VectorKit / Metal, és a felület feloldáskor még élt | 3 |
| Van `.ips`, kód `0x8badf00d`, a főszál a térképnél vagy az `ingest`-nél áll | 4 |
| GPS vagy útvonal fül volt elöl, nem a térkép | 6, a MapKit kiesik |
| A hibanaplóban `track.insert` van, és az app fent maradt | 7, ez nem ez a kilépés |

Egy Run/Hike, MapKit, kialvó kijelző, nyom nélküli kilépés esetén a kilépés közvetlen oka így oszlik meg: 40% memóriaölés a tovább futó döntött térkép miatt, 22% ugyanez a jetsam a vonalak sorszámos újraépítésétől, 16% Metal-crash feloldáskor, 9% watchdog, 7% iránytűzaj mint az ölés indítója, 4% térkép nélküli főszálterhelés, 1% adatbázis, 1% letöltés, 0% saját kilépés.

## Possibility

A zárolt képernyő alatti térképfrissítést és a vonalak teljes újraépítését kell kezelni. Ez a kettő fedi le a leírt kilépés nagy részét, a naplózás pedig közben végig mehet.

A közvetlen okok közül az első, a harmadik, a negyedik és az ötödik ugyanazt csinálja: a kijelző sötét, a folyamat a háttérhelyzet miatt ébren marad, és a MapKit kamerát meg vonalat kap. Ez együtt kb. 72%. A második, a színes vonalak újraépítése, további 22%, és előtérben, hosszú túrán is megtölti a memóriát. Az adatbázis, a letöltés és a saját kilépés nem ezt a hibát adja.

### 1. A térkép álljon meg, amikor a jelenet nem aktív

A rögzítés maradjon. A `CLBackgroundActivitySession`, a pontok fogadása és az SQLite-írás menjen tovább Mindig engedélynél. Ami álljon meg, az a kamera, a vonalrajz és a 10 Hz-es felületfrissítés.

Most nincs `scenePhase` figyelés. Az `OnlineMap` minden szélességre, pontszámra és menetirányra új kamerát ad (`gtl/UI/MapViews.swift`, 468–494):

```swift
.onChange(of: model.trackPoints.count) { _, _ in follow() }
.onChange(of: model.latitude) { _, _ in follow() }
// ...
.onChange(of: model.travelDegrees) { _, _ in follow() }
.onChange(of: model.logging) { _, logging in
    if logging { follow() }
}
```

A motion és a barométer közben a fő soron, 0,1 másodpercenként ír a modellbe, akkor is, ha a kijelző sötét.

A `TrackerScreen` olvassa a `scenePhase`-t, és egy jelzőt tesz a modellre. Ha a jelenet nem `.active`:

- a `follow()` azonnal visszatér, nem állít `MapCameraPosition`-t,
- az iránytű nem forgatja a kamerát,
- a motion és a nyomás a következő ponthoz megmarad, de nem publikál `@Observable` mezőt minden tizedmásodpercben.

Aktívvá váláskor egyetlen `follow()` igazítja a kamerát az utolsó helyzethez. A zárolás alatt összegyűlt köztes kamerapózok nem mennek ki a MapKitnek. Ettől a feloldáskori Metal-visszaállítás és a főszálra zúduló frissítés is lecsendesül.

### 2. A vonal ne épüljön újra minden pontnál

A Run/Hike minden fixet kirajzol, és a szakasz azonosítója a sorszám (`gtl/UI/MapViews.swift`, 504–507):

```swift
ForEach(Array(model.speedRuns.enumerated()), id: \.offset) { _, run in
    MapPolyline(coordinates: coordinates(run.points))
        .stroke(SpeedColor.at(run.bin).color, lineWidth: 4)
```

Ha új színű szakasz születik, vagy a 300-as plafon miatt kettő összeolvad, a későbbi sorszámok elcsúsznak, és a MapKit a vonalak nagy részét eldobja, majd újra létrehozza.

A tárolt track maradjon teljes. A rajzolt track legyen külön: azonos színű pont a legutolsó szakasz végére kerül, új szakasz csak színváltáskor születik, stabil azonosítóval. A képernyőn elég egy ritkított vonal; a 0,5 méterenkénti pont az adatbázisban marad.
