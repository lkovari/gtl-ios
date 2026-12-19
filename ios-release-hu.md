# GPS Track Logger — App Store kiadás

Ez a menet az első feltöltésből készült, 2026. október 10-én, Xcode 27-tel (`27A266a`), egyéni (Individual) fejlesztői fiókkal. A gombok neve ezen a felületen érvényes. Ha egy későbbi Xcode máshogy hív egy gombot, a lenti hibák és a rögzített azonosítók akkor is igazak.

A binárist a Macen, az Xcode Organizerből töltjük fel. Expo és EAS ehhez a projekthez nem kell.

Két weboldal van, a kettő nem ugyanaz:

| Oldal | Mire való |
| --- | --- |
| [developer.apple.com/account](https://developer.apple.com/account) | Tagság, Team ID, tanúsítvány, App ID |
| [appstoreconnect.apple.com](https://appstoreconnect.apple.com) | Szerződés, az app rekordja, szövegek, képek, TestFlight, review, kiadás |

A review kockázatai: [gtl-ios-review-hu.md](gtl-ios-review-hu.md).

## Hol tartunk

Utolsó állás: 2026. október 26., 9:09. Az 1.0.1 (33) a bal oldalon Ready for Distribution. Release this version gomb nincs, a Save szürke, nem kell megnyomni. A kézi kiadás rádiója marad. Az áruházi oldal él: https://apps.apple.com/app/id6821359701

Kész:

- A tagság él. A csapat egyéni, a Team ID `2885GLR3V7`, a név László Lajos Kővári. A Connectben a szerep Account Holder és Admin.
- A Free Apps szerződés Active, 2026. október 8. – 2027. október 8. A Paid Apps szerződés New, és így marad, mert az app ingyenes.
- A digitális szolgáltatásokról szóló uniós nyilatkozat kész: nem kereskedő.
- Az App ID létezik: `com.lkovari.mobile.apps.gtl`.
- Az App Store Connect rekord létezik: név GPS Track Logger, SKU `gtl-ios`, elsődleges nyelv English (U.S.).
- Van Apple Distribution tanúsítvány, 2026. október 10-i dátummal.
- A 16:00-s archive fejlesztői tanúsítvánnyal készült, az állapota Validation failed. Azt nem használjuk.
- Az utána készült archive felment. Az Organizer állapota Uploaded to Apple.
- A TestFlight oldalon az 1.0.1 verzió, a 33-as build, állapota Ready to Submit.
- Az angol (U.S.) és a Hungarian termékoldal el van mentve: promóciós szöveg, leírás, kulcsszavak, support URL, copyright `2026 Laszlo Lajos Kovari`, verzió 1.0.1. A Marketing URL üres. A felirat (Subtitle) ezen a képernyőn nem volt külön mező; ha az App Information kéri, angolul `GPS routes on your iPhone`, magyarul `GPS-útvonal a telefonon`.
- Az adatvédelmi cím válaszolt: `https://lkovari.github.io/KLHome/assets/bigfiles/gtl-ios-private-policy.html` HTTP 200.

Még nincs meg:

- Pricing and Availability: az Add Pricing legyen Free, a Set Up Availability minden ország, Mac és visionOS nélkül. Tax Category marad App Store software.
- Pricing and Availability: ár Free, Mac és visionOS kikapcsolása, ha a felület felajánlja.
- A 33-as build hozzárendelése az 1.0.1 verzióhoz.
- A review válasza. Waiting for Review után In Review, aztán elfogadás vagy elutasítás.

Új lépésnél ezt a szakaszt és a végén a naplót kell kiegészíteni.

## Rögzített adatok

Ezek nem cserélhetők az első rekord után: bundle azonosító, SKU, elsődleges nyelv.

| Mező | Érték |
| --- | --- |
| Xcode-projekt | `gtl.xcodeproj` |
| Scheme | `gtl` |
| Áruházi név | GPS Track Logger |
| Kezdőképernyő, angol | GPS Track Logger |
| Kezdőképernyő, magyar | GTL GPS útvonal napló |
| Bundle azonosító | `com.lkovari.mobile.apps.gtl` |
| SKU | `gtl-ios` |
| Apple ID a Connectben | `6821359701` |
| Elsődleges nyelv | English (U.S.) |
| Verzió az első kiadáson | 1.0.1 |
| Első feltöltött build | 33 |
| Team ID | `2885GLR3V7` |
| Csapat típusa | Individual, egy személy |
| Aláírás | automatikus |
| Áruházi tanúsítvány | Apple Distribution, nem Apple Development |
| Minimum rendszer | iOS 17.0 |
| Készülék | csak iPhone, álló tájolás |
| Kategória | Navigation |
| Titkosítás | csak a rendszer HTTPS-e, mentes |
| Háttérmód | csak Location updates |
| Támogatási e-mail | `laszlo.kovary@gmail.com` |
| Adatvédelmi és támogatási URL | `https://lkovari.github.io/KLHome/assets/bigfiles/gtl-ios-private-policy.html` |
| A lap forrása | `docs/gtl-ios-private-policy.html` |
| Xcode a gépen | 27.0 (27A266a) |

A Team ID a `gtl.xcodeproj/project.pbxproj` fájl `DEVELOPMENT_TEAM` mezője. Egyéni fióknál is van Team ID: az Apple a saját nevedből csinál egyszemélyes csapatot. A `2885GLR3V7` már a 2026. szeptember 27-i első commitban benne volt, a fizetős tagság előtt. Az Xcode minden Apple ID-hoz ad azonosítót, amint belépsz vele. A később megvett Individual tagság ugyanezt az azonosítót tartotta meg.

A Signing & Capabilities oldalon a Team sor a nevet mutatja, **LÁSZLÓ LAJOS KŐVÁRI**, a tízjegyű kódot nem. A kód a fejlesztői portál jobb felső sarkában látszik, a Certificates, Identifiers & Profiles oldalon: `LÁSZLÓ LAJOS KŐVÁRI - 2885GLR3V7`.

## Következő build, röviden

Az első rekord, az App ID, a SKU, a szerződés és a Distribution tanúsítvány megvan. Új buildnél csak ez kell:

1. A General fülön a Version marad, amíg a felhasználónak szánt szám nem nő. A Build legyen nagyobb, mint az utolsó feltöltött. A 33 már fent van, a következő legalább 34.
2. A felső sávban a céleszköz **Any iOS Device (arm64)**. Konkrét iPhone kiválasztva az archive fejlesztői tanúsítványt kaphat.
3. **Product → Clean Build Folder**, aztán **Product → Archive**.
4. Az Organizerben az új sort ellenőrizd: **Validate App**. A MapLibre dSYM sárga figyelmeztetés maradhat.
5. **Distribute App → App Store Connect → Distribute**. A TestFlight Internal Only sort ne válaszd.
6. TestFlight: Apps → GPS Track Logger → TestFlight. Az új build Ready to Submit legyen.
7. Distribution: az új buildet a verzión válaszd ki. Ugyanaz a verziószám alatt a build szám nő. Új, felhasználónak szóló számnál a Connecten új verzió kell.

Ugyanaz a build szám másodszor nem tölthető fel.

---

## 1. Belépés az Xcode-ba

Xcode → **Settings** → bal oldalon **Apple Accounts**. Ez nem a Mac Rendszerbeállításainak Apple-fiók oldala, bár a bal sáv hasonlít rá.

A név megjelenése még nem belépés. Ha a sor mellett **Sign In…** van, arra kell kattintani, és a kétlépcsős azonosítást lezárni. Ezen a MacBookon a második lépés ujjlenyomat volt, SMS nem jött. A kód először a megbízható Apple-készülékekre megy. SMS csak akkor, ha a kódkérésnél a szöveges üzenetet kéred.

A belépés után a névre kattintva ez látszik:

- **Developer Team**
- Role: **Admin**
- zöld **Certificates, Identifiers, & Profiles**
- On Device Testing, a beregisztrált telefonok száma

A Team ID ezen a lapon nincs kiírva. A **Download Manual Profiles** és a **Manage Certificates…** gomb a kézi tanúsítványhoz van. Az aláírás automatikus, a profilokat nem kell kézzel letölteni. A Distribution tanúsítványt a Manage Certificates ablakban lehet megnézni és létrehozni.

A kétlépcsős azonosítás állapota nem itt van. Mac: **System Settings** → a neved → **Sign-In & Security** → **Two-Factor Authentication**. Ha a megbízható készülékek és a telefonszám listája megnyílik, be van kapcsolva.

## 2. Csapat a projekten

1. Nyisd meg a `gtl.xcodeproj` fájlt.
2. Bal oldalon a kék **gtl** projektikon.
3. **TARGETS** alatt a **gtl** sor. A `gtlTests` és a `gtlUITests` maradjon.
4. **Signing & Capabilities**.
5. **Automatically manage signing** bekapcsolva.
6. **Team:** LÁSZLÓ LAJOS KŐVÁRI.
7. **Bundle Identifier:** `com.lkovari.mobile.apps.gtl`.

Ha a Signing Certificate sor **Apple Development**-et mutat, az a telefonos futtatás tanúsítványa. Az archive-nak ettől még Apple Distributionnel kell készülnie. Ezt az Organizer ellenőrzése dönti el, nem ez a sor.

A lapon lejjebb a **Location (When In Use)** és a **Motion** szöveg már a projektből jön. A **Background Modes** részt nyisd le: a **Location updates** legyen bekapcsolva, más háttérmód ne.

## 3. Szerződés és a kereskedői kérdés

App Store Connect → **Business**.

A Free Apps Agreement állapota Active. Ingyenes apphoz bankszámla és adóűrlap nem kell. A Paid Apps sor New marad. A kék sáv, ami a Paid Apps szerződéshez jogi adatot kér, ehhez az apphoz nem feladat.

A Digital Services Act ablak két választ ad. Ehhez az apphoz a második kellett: **I'm not a trader under the DSA or I don't plan to distribute in the EU**. Az app ingyenes, nincs benne vásárlás és hirdetés, egyéni fiók. Az európai áruház ettől elérhető marad, Magyarország is. Kereskedői címet, telefont és e-mailt a termékoldalra nem kell kitenni.

A felugró ablakon van **Next**. A Business oldalon utána már nincs Next. A kész állapot egy zöld sor: **Digital Services Act Compliance**, **You have completed all regulatory requirements at this time.**

## 4. App ID

developer.apple.com/account → **Certificates, IDs & Profiles** → **Identifiers**.

A sor már létezik:

| Name | Identifier |
| --- | --- |
| XC com lkovari mobile apps gtl | `com.lkovari.mobile.apps.gtl` |

A nevet az Xcode adta az első aláíráskor. Új App ID-t a kék pluszszal nem kell létrehozni. Explicit azonosító kell, a `com.lkovari.*` minta áruházi feltöltéshez nem használható.

## 5. Verzió, build, céleszköz

A **General** fülön, a `gtl` targeten:

| Mező | Érték az első kiadáson |
| --- | --- |
| Display Name | GPS Track Logger |
| Bundle Identifier | `com.lkovari.mobile.apps.gtl` |
| Version | 1.0.1 |
| Build | 33, utána mindig nagyobb |
| iPhone Orientation | csak Portrait |
| Minimum Deployments | iOS 17.0 |
| Supported Destinations | egy sor: iPhone, iOS |

A céleszköz nincs a General fülön. Az ablak tetején van, a lejátszás gomb mellett: **gtl**, utána a kiválasztott eszköz. Archive előtt ennek **Any iOS Device (arm64)** kell lennie. Ha ott egy konkrét iPhone neve áll, az Archive fejlesztői aláírást csinál, vagy a menüpont szürke.

A **Supported Destinations** táblázatot nem kell bővíteni. iPad sor nem kell.

## 6. Archive

1. **Product → Clean Build Folder**, ha az előző archive rossz tanúsítvánnyal készült.
2. Céleszköz: **Any iOS Device (arm64)**.
3. **Product → Archive**. A scheme a **gtl**. A teszt scheme-eket nem archiváljuk.
4. Megnyílik az Organizer, bal oldalon **Archives**. A sor: verzió 1.0.1, a build szám, Team LÁSZLÓ LAJOS KŐVÁRI, Architectures arm64.

Az Xcode Cloud ablaka (**Get Started… / Remind Me Later / Don't Ask Again**) nem kell. **Don't Ask Again**. A csomag a saját gépen készül.

## 7. Ellenőrzés

Az Organizer jobb oldalán a kék **Distribute App** alatt a szürke **Validate App**. A varázsló csak a gomb után nyílik.

1. **Validate**, ne a Custom. A szöveg: recommended settings, App Store Connect. Jobb alul a kék **Validate**.
2. Ha a rekord már létezik, a név és a SKU mező nem jön elő. Ha mégis előjön, **Cancel**, és nézd meg az Apps listát. Újra létrehozni nem kell.
3. A vége lehet sárga figyelmeztetés a MapLibre dSYM miatt. Az **Done**. Piros aláírási hiba esetén az archive nem jó, lásd a hibák között.

## 8. Feltöltés

Xcode 27-ben ezen a képernyőn nincs Upload felirat.

1. **Distribute App**.
2. **App Store Connect**. A szöveg: upload app to App Store Connect for testing and release. Jobb alul **Distribute**.
3. A **TestFlight Internal Only** sort ne válaszd. Az a build később nem mehet ki az áruházba.
4. A kulcskarika a **login** kulcskarika jelszavát kéri. Ez a Mac bejelentkezési jelszava, nem az Apple ID jelszava. **Always Allow**, különben minden fájlnál újra kérdezi.
5. A vége: **Upload completed with warnings**, ha csak a MapLibre dSYM hiányzik. Az Organizer Status oszlopa: **Uploaded to Apple**.
6. Ugyanazt az archive-ot mégegyszer ne oszd szét. A 33-as build másodszor nem megy fel.

## 9. TestFlight

A TestFlight nem a Users and Access oldalon van.

1. App Store Connect → **Apps** → **GPS Track Logger**.
2. Felül a **TestFlight** fül.
3. **iOS Builds** → **Version 1.0.1** → build **33**.

Üres oldal, „Submit a build to start testing” szöveggel: a feltöltés még nem ért ide, vagy nem a Distribute futott le, csak a Validate. A Validate nem tölt fel.

A kész build állapota **Ready to Submit**, alatta Expires in 90 days. A tesztelői csoport (Create Group) az első kiadáshoz nem kötelező. A belső tesztelő a fiók felhasználója lehet, ha a telefonra a TestFlight appal akarod feltenni ugyanezt a buildet.

## 10. Verzióoldal

Felül a **Distribution** fül. A cím **iOS App Version 1.0.1** legyen. Az első rekord 1.0-ként jött létre, a feltöltött bináris 1.0.1. A Version mezőt 1.0.1-re kell írni, és **Save**. A buildet csak azonos verziószámhoz lehet választani.

Ezen az oldalon, angolul (English U.S.):

- Description, Keywords, Support URL, Copyright: a szövegek lent.
- Version: `1.0.1`.
- Marketing URL: üres.
- Routing App Coverage File: üres. Az app útvonalat kér az Apple-től, más appnak nem ad.
- App Clip: üres.
- Promotional Text: nem kötelező. Ha kitöltöd, a lenti mondat. Később review nélkül cserélhető.
- App Preview: videó. Nem kell. A menüpont a General közelében lehet, oda fájlt nem töltünk.
- A Header / Drag and drop to add an asset terület a termékoldal fejlécéhez van. Oda nem kell kép.
- **Add for Review** csak akkor, ha a képek, a build, az adatvédelem, a korhatár és a review-adatok is megvannak. Az Add for Review még nem a végső küldés.

A support cím 2026. október 10-én HTTP 200-at adott.

---

## Hibák, ahogy jöttek

### A Team ID nincs a Signing oldalon

A Team legördülő a személynevet mutatja. A `2885GLR3V7` a projektfájlban és a fejlesztői portál fejlécében van. A kettő ugyanaz a csapat, ha a portálon ez a szám áll a név mellett.

### A kétlépcsős azonosítás nem küld SMS-t

A megbízható iPhone, iPad, Mac és óra kapja a kérdést. Ezen a gépen a belépés ujjlenyomatot kért, mert a MacBook már megbízható készülék. Ez a második lépés. Az SMS a tartalék, külön kell kérni.

### A Business oldalon nincs Next

A Next a Digital Services Act felugró ablakán volt. A választás után az ablak bezárul. A Business lapon a zöld megfelelőségi sor a kész állapot. A Free Apps Active. A Paid Apps New marad.

### Az App ID már létezett

Az Identifiers listában egy sor van, `com.lkovari.mobile.apps.gtl`. Második azonosítót nem hoztunk létre.

### Az Xcode Cloud ajánlata

Archive közben jött: „Xcode Cloud can automate app signing and distribution”. Nem kell. Don't Ask Again, aztán Product → Archive.

### A névbe láthatatlan karakter került

A Validate varázsló létre akarta hozni a rekordot, mert a Connectben még nem volt app. A Name mezőbe beillesztett szöveg így ment el, a napló szerint:

```text
GPS Track Logger

GPS Track Logger
```

Két sor, köztük üres sor. Az Apple 409-et adott: `ENTITY_ERROR.ATTRIBUTE.INVALID.INVALID_CHARACTERS`. A szöveg: App Name must not contain control characters. A rekord ebből a kérésből nem jött létre. A nevet billentyűvel kell beírni, egy sorban: `GPS Track Logger`. Beillesztés a chatből sortörést vihet.

A SKU `gtl-ios`. A `com.lkovari.mobile.apps.gtl-ios` SKU-nak megfelelne, de nem ezt használjuk. A Bundle Identifier mezőbe azt beírni nem szabad. Ott `com.lkovari.mobile.apps.gtl` marad.

### DistributionAppRecordProviderError error 0

A hibás név után az Xcode ezt az üres hibát mutatta. A feltöltött naplóban nincs második Apple-kérés. Ez az Xcode saját hibája a sikertelen létrehozás után, nem új elutasítás. Cancel, és a név újrabeírása, vagy a rekord létrehozása a weben.

### A SKU, a bundle és a név már foglalt

A tiszta űrlap Nextje három hibát adott: a SKU foglalt, a bundle foglalt, a név foglalt. A rekord addigra már létrejött, az Xcode másodszor próbálta létrehozni. A megoldás a **Cancel**, nem a Previous. A Previous visszavisz az űrlapra, és a Next megint létrehozással próbálkozik.

Az Apps listán a **GPS Track Logger** ott volt, állapot Prepare for Submission. Új rekordot nem kell csinálni. A Validate App újraindítása a létező rekordot használja, és a névmezőt nem kérdezi meg.

### Az archive Apple Development tanúsítvánnyal készült

A 2026. október 10. 16:00-s archive ellenőrzése ezt írta, a `gtl` binárisra és a `gtl.app/Frameworks/MapLibre.framework/MapLibre` fájlra is:

Invalid Signature. A distribution tanúsítvány kell, nem ad hoc és nem development. A csomag ne szimulátoros build legyen.

A fájlon a `codesign` ezt mutatta:

```text
Authority=Apple Development: laszlo.kovary@gmail.com (FSTG7Y6325)
TeamIdentifier=2885GLR3V7
```

Mindkét fájl ugyanezzel a fejlesztői tanúsítvánnyal volt aláírva. Az áruház ezt elutasítja.

A Manage Certificates ablakban utána két sor volt:

- Apple Development Certificates: LK's MacBook Pro, 2026. szeptember
- Apple Distribution Certificates: Apple Distribution, 2026. október 10.

A tanúsítvány létrehozásakor nem jött kulcskarika-ablak. Az archive aláírásakor igen: a codesign a login kulcskarika **Apple Distribution: LÁSZLÓ LAJOS KŐVÁRI** kulcsát kérte. A jelszó a Mac bejelentkezési jelszava. Always Allow.

A 16:00-s archive-ot nem lehet megjavítani. Új kell:

1. Product → Clean Build Folder.
2. Céleszköz: Any iOS Device (arm64).
3. Product → Archive.
4. Az Organizerben az új, későbbi sort válaszd. A réginek az állapota Validation failed marad.

Az új archive ellenőrzése lefutott. Piros aláírási hiba nem volt.

### MapLibre dSYM hiányzik

Sárga figyelmeztetés, az ellenőrzésen és a feltöltésen is:

```text
The archive did not include a dSYM for the MapLibre.framework with the UUIDs [668B439A-23D0-3BE7-B1DB-42CC0634389E].
```

A MapLibre 6.31.0 csomagja (`maplibre-gl-native-distribution`) csak az xcframeworköt tartalmazza: `ios-arm64` és `ios-arm64_x86_64-simulator`. dSYM nincs benne, ezért az archive-ba sem kerül. A saját app dSYM-je megvan: `gtl.app.dSYM`. A figyelmeztetés azt jelenti, hogy egy MapLibre-n belüli összeomlást az Apple nem tud sorra bontani. A feltöltést nem állítja meg.

Az ablak címe **Validation completed with warnings** vagy **Upload completed with warnings**. **Done**. Nem kell újra archiválni miatta, és a Distribute-ot sem kell emiatt megismételni.

### A TestFlight oldal üres

A Validate nem tölt fel. Az első TestFlight megnyitáskor a Builds alatt ez állt: Submit a build to start testing. A Distribute App → App Store Connect → Distribute után a 33-as build megjelent, Ready to Submit.

### A Distribution oldal 1.0-t mutatott

A rekord verziója 1.0 lett, a bináris 1.0.1. A Version mezőt 1.0.1-re írtuk. A cím ezután **iOS App Version 1.0.1**. Enélkül a 33-as build nem választható ehhez a verzióhoz.

---

## Áruházi szövegek

A nyelv a verzió oldal tetején English (U.S.). A magyar a nyelv plusz gombjával jön, Hungarian. A promóciós szöveg később review nélkül cserélhető. A leírás, a felirat, a kulcsszavak és a képek a verzióval mennek review-ra.

Határok: név 30, felirat 30, promóciós szöveg 170, kulcsszavak 100, leírás 4000. A kulcsszavakban a vessző után nincs szóköz.

### English (U.S.)

Name: `GPS Track Logger`

Subtitle:

```text
GPS routes on your iPhone
```

Promotional text, nem kötelező:

```text
Record a route on this iPhone. The track stays on the phone. Share it as GPX or KMZ.
```

Description:

```text
GPS Track Logger records a route on your iPhone and keeps the accepted points in a database on the phone.

Log a walk, run, hike, ride, drive, flight, or boat trip. The line is colored by speed. Saved routes open on the map or leave the phone as GPX 1.1 and KMZ, through the share sheet or the Files app.

Online maps are Apple Maps: standard, satellite, and hybrid. Place search, a route to a point you tap, and an address lookup send Apple the coordinate or the map area needed for that request. The logged track is not uploaded to the developer, and nothing stored on the phone is shared with a third party.

Offline maps use one downloaded region at a time, OpenStreetMap or Turistautak.hu. The file stays on the phone. OpenStreetMap is credited on the map. Turistautak.hu and MapLibre are credited in About.

The compass shows magnetic and true heading. When the iPhone has a barometer, barometric altitude is stored with the route.

Location is used only While Using the App; the app never asks for Always. After you tap Start, recording continues while the screen is locked or another app is open, with the blue location indicator, until you tap Stop. Precise Location is required to start a recording.

There is no account, no advertising, and no tracking.

Continued use of GPS running in the background can dramatically decrease battery life.
```

Keywords:

```text
gps,track,gpx,kmz,hike,bike,run,compass,offline,logger,route,walk,altitude
```

Support URL és Privacy Policy URL:

```text
https://lkovari.github.io/KLHome/assets/bigfiles/gtl-ios-private-policy.html
```

Marketing URL: üres.

Copyright: `2026 Laszlo Lajos Kovari`

### Hungarian

Name: `GTL GPS útvonal napló`

Subtitle: `GPS-útvonal a telefonon`

Promotional text, nem kötelező:

```text
Rögzíts útvonalat ezen az iPhone-on. A nyomvonal a telefonon marad. Megosztás GPX-ben vagy KMZ-ben.
```

Description:

```text
A GPS Track Logger útvonalat rögzít az iPhone-on, és az elfogadott pontokat a telefon adatbázisában tartja.

Gyaloglás, futás, túra, kerékpár, autó, motor, repülő vagy hajó. A vonal színe a sebesség. A mentett útvonal megnyílik a térképen, vagy GPX 1.1 és KMZ formában kimegy a megosztón és a Fájlok appon.

Az online térkép az Apple térképe: standard, műhold és hibrid. A helykeresés, a koppintott pontig kért útvonal és a címlekérdezés az Apple-nek küldi az ehhez szükséges koordinátát vagy térképablakot. A naplózott nyomvonal nem kerül a fejlesztő szerverére, és a telefonon tárolt adat nem kerül harmadik félhez.

Az offline térkép egy letöltött régió: OpenStreetMap vagy Turistautak.hu. A fájl a telefonon marad. Az OpenStreetMap hozzárendelése a térképen van. A Turistautak.hu és a MapLibre a névjegyben van.

Az iránytű mágneses és valódi északot mutat. Ha az iPhone-ban van barométer, a barometrikus magasság az útvonallal együtt tárolódik.

Az app csak „Az app használata közben” helyengedélyt kér, Mindig engedélyt nem. Az Indítás után a rögzítés zárolt képernyőn és másik app mellett is folytatódik, a kék helyjelzővel, amíg a Leállítást meg nem nyomod. A rögzítéshez pontos hely kell.

Nincs fiók, nincs hirdetés, és nincs követés.

A háttérben folyamatosan futó GPS jelentősen csökkentheti az akkumulátor üzemidejét.
```

Keywords:

```text
gps,útvonal,nyomvonal,gpx,kmz,túra,kerékpár,futás,iránytű,térkép,magasság
```

A What’s New az első verziónál gyakran nem jelenik meg. Ha kéri: `First App Store release.` Magyarul: `Első App Store kiadás.`

## Képernyőképek

iPad-készlet nem kell. A target csak iPhone.

A kötelező sor a 6,9 hüvelykes kijelző. A fájlok 1320×2868 PNG-k, RGB, alfa nélkül, állók. App Preview videó nem kell. A képek helye: `docs/images/app-store/iphone-6.9-inch/`.

| Sorrend | Fájl | Mit mutat |
| --- | --- | --- |
| 1 | `01-map.png` | Térkép, sebesség szerint színezett nyomvonal |
| 2 | `02-route.png` | Útvonal, sebesség, magassági profil |
| 3 | `03-gps.png` | GPS: koordináták, pontosság, magasság |
| 4 | `04-compass.png` | Iránytű |
| 5 | `05-offline-maps.png` | Offline térképek |
| 6 | `06-saved-tracks.png` | Mentett útvonalak |
| 7 | `07-settings.png` | Beállítások |
| 8 | `08-about.png` | Névjegy |

A verzió oldalon a nyelv English (U.S.), a fül **App Previews and Screenshots**. A videónak nincs külön doboza. Ugyanabba a szaggatott mezőbe lehetne húzni, a számláló **0 of 3 App Previews**. Oda videót nem töltünk. A képek ugyanebbe a mezőbe mennek, azok a **0 of 10 App Screenshots** számlálót növelik.

A Media Manager iPhone füle alatt egy kötelező sor van: **iPhone with Dynamic Island (medium display)**. Álló képméret: 1179×2556 vagy 1206×2622. A 1320×2868-as fájlok ide nem jók. Belőlük készült egy 1206×2622-es sorozat, alfa nélkül: `docs/images/app-store/iphone-6.3-inch/`. Ezt a nyolcat kell behúzni, 01-től 08-ig. Az iPad, az Apple Watch és az iMessage fül üresen marad. Videó nem kell. A Header mezőbe nem ezek a képek kerülnek. Ezen a Media Manager lapon nincs Save gomb. A kép feltöltése ment. Vissza a bal felső **iOS App 1.0.1** link. A verzió oldalon a Save szürke marad, ha nincs új szövegmódosítás. Ez nem hiba: a képet a Media Manager már elmentette. A képek akkor vannak meg, ha az App Previews and Screenshots mezőben a bélyegképek látszanak, nem az üres szaggatott terület.

A kép a futó appot mutassa. Az ikont külön mezőbe nem töltöd, a 1024-es ikon az archive-ban van.

## Adatvédelem, korhatár, ár

App Privacy: követés nincs. Gyűjtött adat nincs. A címke Data Not Collected. Precise Location sort nem jelölünk. A `gtl/PrivacyInfo.xcprivacy` gyűjtött-adat tömbje üres. Barométerrel és már engedélyezett hellyel előtérben egy kb. 100 méterre kerekített pozíció megy a met.no-ra és az aviationweather.gov-ra, a track nem, és a tájékoztató ezt írja.

Korhatár: 4+. Erőszak, szexualitás és a többi gyakoriság None. Korlátlan webes tartalom nincs. Felhasználói közösségi tartalom nincs. Made for Kids nincs.

Ár: Free. Az „iPhone and iPad Apps on Apple Silicon Macs” és a visionOS elérhetőség kikapcsolva, ha a Pricing and Availability felajánlja. A projekt `SUPPORTS_MACCATALYST` és a visionOS jelzője is ki van kapcsolva.

Kategória, elsődleges: Navigation. Másodlagos, ha kéri: Travel.

## Build a verzióhoz, review, beküldés

A 33-as build a TestFlight listában Ready to Submit. A Distribution verzióoldalon a Build szakaszban ezt kell kiválasztani. Üres lista: a verziószám nem 1.0.1, vagy a feldolgozás még tart.

Bejelentkezés nincs. Sign-in required kikapcsolva.

App Review Information, angolul. Az áruházban nem jelenik meg.

- Név: a tagságon lévő név.
- Telefon: amin a review napjaiban elérnek.
- E-mail: `laszlo.kovary@gmail.com`.

Notes:

```text
GPS Track Logger is an iPhone-only app (portrait, iOS 17+). There is no account and no demo login.

First launch shows a short disclaimer. Accept opens the tracker. Refuse stays on that screen and does not record. The privacy policy link on that screen is:
https://lkovari.github.io/KLHome/assets/bigfiles/gtl-ios-private-policy.html
The same link is in Settings and in Help. Support email in About: laszlo.kovary@gmail.com

Location permission:
- The app asks only for While Using the App. There is no Always prompt.
- Recording starts only from the foreground with Start. After Start, recording continues while the screen is locked or the app is in the background, and the blue location indicator stays visible until Stop.
- Precise Location is required. Reduced accuracy does not start a recording.
- Force quitting the app stops the recording; it does not restart on its own.
- If location is denied or Precise Location is off, Start and the location button show an alert on any tab with Open Settings. The GPS tab explains it as well.

Diagnostics: About → Error log shows the on-device error log. Saved tracks → select one track → Recorded points shows that track's stored points as a table.

The logged route, acceleration, and lean angle stay in SQLite on the phone. An iPhone backup includes that database. Downloaded map files are excluded from backup. The track is not uploaded to the developer, and no stored data is shared with any third party; it leaves the phone only through a GPX or KMZ export the user starts.

Apple Maps (standard, satellite, hybrid), place search, a route to a tapped point, and address lookup send Apple the coordinate or map area needed for that request.

Offline maps are optional. OpenStreetMap regions (from the Hochschule Esslingen HTTPS mirror of download.mapsforge.org) and one Turistautak.hu file can be downloaded; the server sees the IP address and the requested file. On a mobile network the app asks before the download and shows the size. The corner credit is “© OpenStreetMap contributors” or “© Turistautak.hu”. About lists MapLibre Native (BSD) as well.

Background mode is Location only, and only while a recording started with Start is running (While Using the App, CLBackgroundActivitySession).

No ads, no tracking, no App Tracking Transparency prompt. Encryption is HTTPS only (exempt).
```

A telefonszám a Contact mezőbe kerül, a jegyzetbe nem.

Kiadás: az első verziónál **Manually release this version**. A jóváhagyás után a Release this version gomb teszi ki az áruházba.

1. **Add for Review**. A piros mezőt pótold.
2. **Submit to App Review**. Az Add for Review önmagában nem küldi el.

Állapotok: Prepare for Submission, Waiting for Review, In Review, Pending Developer Release, Ready for Sale. Elutasításnál a Resolution Center. Az első app egy új fiókon tovább tarthat, mint egy későbbi frissítés.

A feltöltés, a beküldés, a jóváhagyás és a Ready for Sale négy külön állapot.

## Elutasítás

| Jel | Hol látszik | Teendő |
| --- | --- | --- |
| Invalid Signature, Apple Development | Validate App, piros | Új archive, Any iOS Device, Apple Distribution. A régit ne töltsd fel. |
| MapLibre dSYM, sárga | Validate és Upload | Done. A feltöltés mehet. |
| SKU vagy bundle vagy név already used | Rekord létrehozása | A rekord megvan. Cancel. Ne hozz létre másodikat. |
| Névben control character | Rekord létrehozása | A nevet egy sorban, billentyűvel: GPS Track Logger. |
| ITMS-91053 vagy ITMS-91061 | Feltöltés | Privacy manifest. Új archive, magasabb build szám. |
| 5.1.1 adatkezelés | Review | A lap, a kérdőív és az első képernyő ugyanazt mondja. |
| 2.5.4 háttér-hely | Review | „Az app használata közben”, Start után zárolva is rögzít, a kék jelző a Stopig látszik. |
| 2.3.3 a kép nem a futó app | Review | Új 6,9 hüvelykes kép. |

Bináris változás mindig új build szám. Részletes lista: [gtl-ios-review-hu.md](gtl-ios-review-hu.md).

## Ellenőrzőlista a Submit előtt

- [x] Tagság él, Free Apps Active, DSA kész, Paid Apps New.
- [x] Team ID `2885GLR3V7`, Signing oldalon a név, bundle `com.lkovari.mobile.apps.gtl`.
- [x] App ID és az app rekord megvan. SKU `gtl-ios`. Név GPS Track Logger.
- [x] Apple Distribution tanúsítvány megvan.
- [x] Új archive, Uploaded to Apple. A 16:00-s Validation failed sort nem használjuk.
- [x] TestFlight: 1.0.1 (33), Ready to Submit.
- [x] A Distribution verziószáma 1.0.1.
- [x] Az adatvédelmi cím HTTP 200.
- [x] Angol leírás, kulcsszavak, support URL, copyright elmentve.
- [x] Magyar név, leírás, kulcsszavak, support URL, copyright. A felirat mező ezen az oldalon nem volt.
- [x] Kötelező iPhone-képek, 1206×2622, angolul és magyarul. App Preview videó nincs. Header kép nincs. iPad, Apple Watch és iMessage üres.
- [x] Adatvédelem: Data Not Collected. A Privacy Policy URL a támogatási cím. A User Privacy Choices URL üres. A Publish csak a címkét teszi közzé, az appot nem.
- [x] Korhatár: 4+ (172 ország), Brazília AL, Korea ALL, Vietnám 00+. Kategória Navigation és Travel.
- [ ] Ár Free. Mac és visionOS kikapcsolva. Felirat és Content Rights, ha még üres.
- [x] A 33-as build a verzióhoz választva. Review-jegyzet, telefon, e-mail. Bejelentkezés nincs.
- [x] Submit for Review, 2026-10-10 18:46. Állapot Waiting for Review. Submission ID `ec4211bc-c5c8-472b-b433-0b231b08d1a0`.

## Napló

Új lépésnél ide kerül egy sor: dátum, mi történt, ha hiba volt, mi oldotta meg.

- 2026-10-10. Egyéni fiók, Team ID `2885GLR3V7`, a projektből és a portál fejlécéből egyeztetve. A kétlépcsős azonosítás él, a Macen ujjlenyomat a második lépés.
- 2026-10-10. DSA: nem kereskedő. Free Apps Active. Paid Apps New.
- 2026-10-10. App ID már létezett: `com.lkovari.mobile.apps.gtl`.
- 2026-10-10. Archive 16:00, Apple Development aláírás. Validate elutasította a `gtl` és a MapLibre aláírását. Megoldás: Apple Distribution tanúsítvány, Clean Build Folder, Any iOS Device, új archive.
- 2026-10-10. A rekord létrehozása először a név sortörése miatt 409. Aztán a rekord mégis létrejött, a második létrehozás foglaltsági hibát adott. Cancel. Az Apps listán GPS Track Logger.
- 2026-10-10. Az új archive Validate és Upload sárga MapLibre dSYM figyelmeztetéssel kész. Uploaded to Apple. TestFlight: 1.0.1 (33), Ready to Submit.
- 2026-10-10. A Distribution oldal verziója 1.0 volt, átírva 1.0.1-re. A promóciós szöveg nem kötelező. Az App Preview videó nem kell.
- 2026-10-10, 16:53. Az angol termékoldal elmentve.
- 2026-10-10, 16:55. A Hungarian lokalizáció elmentve.
- 2026-10-10, 17:08. A Media Manager lapon nincs Save. Vissza az iOS App 1.0.1 linkre a verzióoldal Save gombja szürke, ha a szöveg nem változott. A kép akkor mentett, ha a bélyegképek látszanak.
- 2026-10-10, 17:09. A kötelező iPhone-képek megvannak.
- 2026-10-10, 17:12. App Privacy közzétéve: Data Not Collected. A Publish csak a címkét tette ki.
- 2026-10-10, 17:16. App Information: a kategória már Navigation és Travel, a bundle, a SKU és az elsődleges nyelv jó. Az Apple ID `6821359701`. Üresen marad: titkosítási dokumentum, vietnámi játékengedély, orvostechnika, szerverértesítés, shared secret. A DSA sor már non-trader. A Remove App gombot nem szabad megnyomni.
- 2026-10-10, 17:24. A korhatár elmentve: 4+, Brazília AL, Korea ALL, Vietnám 00+.
- 2026-10-10, 17:26. App Information Saved. Felirat angolul: GPS routes on your iPhone. Content Rights: a harmadik fél anyagához a jog megvan. Kategória Navigation és Travel. Tax Category: App Store software, ezen nem kell változtatni.
- 2026-10-10, 17:32. Az elérhetőség 175 ország, állapot Available on App Release. Ezen a lapon nincs Save. A Pre-Order nem kell. Vissza a Pricing and Availability link.
- 2026-10-10, 18:25. A Pricing oldalon az Apple Silicon Mac, az Apple Vision Pro és az Apple School Manager kedvezményes ár pipája ki van véve. A terjesztés Public. A Private sort nem szabad választani. A Remove App From Sale linket nem szabad megnyomni. Utána Save, ha a gomb kék.
- 2026-10-10, 18:41. A Notes mezőben megvan az eleje, a Location permission rész és az utolsó mondat (Encryption is HTTPS only). A jegyzet teljes. A Sign-in required üres.
- 2026-10-10, 18:43. Az Add for Review ezt írta: You must enter a Privacy Policy URL in App Privacy. A verzióoldal Support URL-je nem helyettesíti.
- 2026-10-10, 18:45. A Privacy Policy URL megvan, magyarul is. A verzió Ready for Review, a piszkozatban az iOS App 1.0.1 (33). A Header üres, az nem kötelező. A Submit for Review küldi el a review-ra. Az Add for Review önmagában még nem küldte el.
- 2026-10-10, 18:46. Beküldve. Waiting for Review. Submission ID `ec4211bc-c5c8-472b-b433-0b231b08d1a0`.
- 2026-10-11, 7:45. A 2.1 levél hat pontot kér, plusz egy fizikai iPhone-on készült képernyővideót, ami az indítással kezdődik. Fiók, felhasználói tartalom és fizetős funkció nincs, ezek a videóban nem szerepelnek. A válasz a Reply to App Review alatt megy, angolul, és ugyanez a lényeg a Notes mezőbe is. A 33-as build maradhat. A Resubmit a válasz után él.
- 2026-10-11, 14:55. Az Unresolved Issues a 2.1 elutasítás nyitott állapota, nem új hiba a válaszban. Új Apple-levél nincs, a Messages továbbra is kettő. A sor Ready for Review. A Resubmit to App Review kék és aktív. Azt kell megnyomni. A Cancel Submission nem kell.
- 2026-10-11, 14:57. A beküldés közvetlen címe Chrome-ban nyílik. Safari üres oldalt ad, ha azon a böngészőn nincs bent az App Store Connect munkamenet. A Resubmit a Chrome-os lapon megy.
- 2026-10-11, 14:56. A kék Resubmit to App Review elküldte. Állapot Waiting for Review. Date Submitted: Oct 11, 2026 at 2:56 PM. A 33-as build és a 9:10-es válasz a szálon maradt.
- 2026-10-11, 16:06. Az App Review menü mellett piros jel van. A menüpont már ki van választva, a kattintás nem nyit új lapot. A dátum a 14:56-os beküldést nyitja, Waiting for Review, új levél nélkül. A jel a reggeli elutasítás nyoma, amíg az új vizsgálat le nem zárja. További kattintás nem kell.
- 2026-10-11, 16:11. Ennél a kiadásnál egy áruházi review van. Az első kör október 10., 18:46, elutasítás október 11., 2:44, 2.1 információkérés. A második kör október 11., 14:56, Waiting for Review, ugyanaz a 33-as build. Tesztelői kört nem kell kiadni. A TestFlighton a build attól látszik, hogy az áruházi feltöltés oda érkezik. Belső tesztelő csak a fiók felhasználója lehet. Külső tesztelő külön béta-review. Elfogadás után nincs második production review. Kézi kiadásnál a Pending Developer Release állapotban a Release this version gomb teszi ki az áruházba.
- 2026-10-16, 22:36. Öt napja Waiting for Review, In Review még nincs. Új levél nincs. A Last Updated By Apple a sor frissítése, nem új kérdés. A piros jel és a két régi üzenet maradhat. A Cancel Submission nem kell.
- 2026-10-16, 22:39. Ezen a napon már ment érdeklődés az Apple-nek a várakozás miatt. A 22:36-os beküldési lapon a Messages száma továbbra is kettő, tehát a levél nem ezen a szálon látszik, vagy a lap még nem frissült. Második érdeklődést nem kell küldeni. Várakozás az Apple válaszára és az In Review állapotra.
- 2026-10-18, 10:29. Készült egy második érdeklődés piszkozata. Az állapot a piszkozatban „in review” volt, a lap szerint Waiting for Review, a review nem folytatódik, mert el sem indult. A pénteki levélre vasárnap délelőtt még nem telt el egy munkanap. Ezt a levelet most nem kell elküldeni. Ha 2026-10-20 délutánig nincs válasz és az állapot Waiting for Review, a javított szöveg mehet, ugyanoda, ahova a pénteki ment. A Cancel Submission nem kell.
- 2026-10-23, 7:31. Tizenkét nap Waiting for Review. A Messages továbbra is kettő: az október 11-i 2:44-es Apple-levél és a 9:10-es válasz. In Review nincs. Az október 16-i érdeklődés a szálon nem látszik, és válasz sem érkezett. Most mehet az állapotkérő levél, ugyanoda, ahova az október 16-i ment. Ha ott nincs válaszmező, a developer.apple.com/contact App Review témája, a Submission ID-val. A Cancel Submission nem kell.
- 2026-10-23, 7:34. A levélbe belekerült, hogy a 2.1 kérést ugyanazon a napon teljesítette, a beküldés azóta Waiting for Review, tehát a választ és a videót még nem nézték meg, és minden további kérést teljesít, ha leírják, mi kell.
- 2026-10-23, 7:42. A kapcsolatűrlap az App Review Status. Az Apple Account of the App mezőbe az app 10 számjegyű Apple ID-ja kerül: `6821359701`. Nem a Team ID, nem a Developer ID, és nem az e-mail. A Related Apps üres marad. A Platform iOS.
- 2026-10-23, 7:45. A levél elment. Case ID: `103005767416`. A válasz a `laszlo.kovary@gmail.com` címre jön. A beküldés ettől még Waiting for Review marad. Újabb jegyet nem kell nyitni. A Cancel Submission nem kell.
- 2026-10-26, 9:04. A beküldés Review Completed, az iOS App 1.0.1 (33) Approved. A Messages továbbra is kettő, új levél nincs. Ez a lap a vizsgálat jegyzőkönyve, kiadás gomb nincs rajta. A kiadás kézi volt, ezért a verzióoldalra kell menni: a kék iOS App 1.0.1 sor, vagy a Distribution alatti 1.0.1. Ott az állapot Pending Developer Release, a gomb Release this version. Második review nincs. A 103005767416 jegyre nem kell új levél.
- 2026-10-26, 9:09. A verzióoldal bal oldalán 1.0.1 Ready for Distribution. A jobb felső sarokban csak a szürke Save van. A Manually release this version be van jelölve, a másik két rádió nincs. Ezen a lapon nincs Release this version, mert az állapot már a kiadás utáni. A rádiót nem kell átállítani, a Save nem kell. Az áruházi oldal betölt: https://apps.apple.com/app/id6821359701 Ingyenes, csak iPhone, 4+, Navigation, angol és magyar, 11,4 MB, iOS 17. A kereső később éri utol a közvetlen oldalt.
