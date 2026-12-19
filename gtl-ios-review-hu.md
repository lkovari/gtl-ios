# GTL iOS — App Store review

Átnézett fa: `gtl/`, `gtl.xcodeproj`, `gtl/Info.plist`, `gtl/InfoPlist.xcstrings`, `gtl/PrivacyInfo.xcprivacy`. Verzió a projektben: 1.0.1 (33). Irányelvek: [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), a kötelező ok-API leírás ([Describing use of required reason API](https://developer.apple.com/documentation/bundleresources/privacy_manifest_files/describing_use_of_required_reason_api)), és az OpenStreetMap ODbL hozzárendelés ([openstreetmap.org/copyright](https://www.openstreetmap.org/copyright)).

A sorrend: Critical, High, Medium, Low. Critical feltöltéskor vagy az első emberi review-n elutasítás. High gyakori elutasítási ok. Medium akkor üt, ha a reviewer végigmegy a helyengedéllyel, a letöltéssel vagy a névjeggyel. Low önmagában ritkán állít meg egy buildet.

## Critical

### C1. A privacy manifestből hiányzik a fájlidő és a szabad lemezhely

**Állapot:** javítva

**Hol:** `gtl/PrivacyInfo.xcprivacy` 24–34. sor. A hívások: `gtl/UI/TrackerModel.swift` 1038–1041. sor, `gtl/Maps/MapDownloader.swift` 99–103. sor.

**Probléma:** A manifest csak a UserDefaults okot deklarálja (`CA92.1`). A helyindex a térképfájl módosítási idejét olvassa (`FileManager.attributesOfItem`, `.modificationDate`). A letöltés előtt a kód a `volumeAvailableCapacityForImportantUsageKey` kulcsot kéri le.

**Miért probléma:** Ezek a Required Reason API kategóriák: `NSPrivacyAccessedAPICategoryFileTimestamp` és `NSPrivacyAccessedAPICategoryDiskSpace`. 2024 májusa óta az App Store Connect a binárist feltöltéskor ellenőrzi. Hiányzó deklarációnál a levél azonosítója ITMS-91053, a build nem kerül review-ra.

**Javítás:** A `NSPrivacyAccessedAPITypes` tömbbe két új szótár kerül, a meglévő UserDefaults mellé.

- Fájlidő: `NSPrivacyAccessedAPICategoryFileTimestamp`, ok `C617.1`. Ez az app konténerében lévő fájl metaadata.
- Lemezhely: `NSPrivacyAccessedAPICategoryDiskSpace`, ok `E174.1`. A letöltés enélkül nem indul, és a kapott szám nem hagyja el a készüléket. Az Apple kivétele kifejezetten megengedi, hogy helyhiány miatt ne induljon el egy letöltés.

**Miért oldja meg:** A deklarált ok egyezik a tényleges hívással, ezért az automatikus ellenőrzés átengedi a binárist.

### C2. A belinkelt adatvédelmi nyilatkozat az Android alkalmazást írja le

**Állapot:** forrás kész, közzététel a feltöltés előtt kell. A lap a `docs/gtl-ios-private-policy.html` fájlban van, az app erre a címre mutat: `https://lkovari.github.io/KLHome/assets/bigfiles/gtl-ios-private-policy.html`. A KLHome oldalra másolás még a feltöltés előtti lépés.

**Hol:** a link `gtl/UI/SecondaryScreens.swift` 300–302. sor. A céloldal: `https://lkovari.github.io/KLHome/assets/bigfiles/gtl-privacy-policy.html` (ellenőrzés: 2026. szeptember 28., a lapon „Last updated: 4 September 2026”).

**Probléma:** A lap a GTL iOS bundle azonosítóját viseli, a tartalma viszont az Android változó: Google Térkép csempe és Maps SDK API-kulcs, Room és DataStore, Google-fiókos biztonsági mentés kikapcsolása, előtér-szolgáltatás értesítéssel, műholdállapot (L1/L5, Galileo, GLONASS, BeiDou), környezeti hőmérséklet, KML export, Android megosztó. Az iOS alkalmazás MapKitet használ, GPX-et és KMZ-t ír, a hőmérsékletet nem tárolja, és nincs Google API-kulcs.

**Miért probléma:** Az 5.1.1 előírja, hogy az adatkezelés leírása igaz legyen, és a nyilatkozat az appból könnyen elérhető legyen. A reviewer ezt a linket nyitja meg. Egy másik platform leírása félrevezető adatkezelési nyilatkozat.

**Javítás:** Külön iOS nyilatkozat, ugyanazon a stabil URL-en vagy új URL-en, angolul és magyarul. Írja le, ami tényleg történik:

- a nyomvonal, a gyorsulás és a dőlés a telefon SQLite adatbázisában marad
- a MapKit térkép, a helykeresés, az útvonal (`MKDirections`) és a cím (`CLGeocoder`) koordinátát vagy a térképablakot az Apple-nek küld
- az OSM- és a Turistautak-letöltésnél a kiszolgáló látja az IP-címet és a kért fájlt
- a háttérben futó helymeghatározás csak naplózás közben, Always engedéllyel
- a mozgás és a barométer csak naplózás közben
- az export a Fájlok appba és a rendszer megosztójába kerül
- a biztonsági mentés állapota egyezzen a C4. pont javításával
- nincs fiók, hirdetés, követés

Az App Store Connect adatvédelmi kérdőíve ugyanezt a listát mondja. A manifestben maradjon a pontos hely, app-funkció, nem kapcsolt azonosítóhoz, nem követésre.

**Miért oldja meg:** A lap, a kérdőív és a bináris ugyanazt az iOS adatfolyamot írja le, ezért az 5.1.1 összevetésen nem bukik el.

### C3. A nyitó szöveg és a Súgó azt állítja, hogy a helyzet nem megy sehova

**Állapot:** javítva

**Hol:** `gtl/UI/GtlApp.swift` 57–60. sor. Ugyanez a Súgó használati bekezdésében: `gtl/UI/SecondaryScreens.swift` 234–237. sor („Nothing is uploaded.” / „Semmi nem kerül fel szerverre.”). A tényleges küldés: `gtl/UI/TrackerModel.swift` 435–452. sor (`CLGeocoder.reverseGeocodeLocation`), 513–524. sor (`MKDirections`), 652–660. sor (`MKLocalSearch`, a régió középpontja a saját fix).

**Probléma:** Az első képernyő mindkét nyelven azt mondja, hogy a GTL a helyzetet nem küldi szerverre. A Súgó használati blokkja ugyanezt ismétli. A Térkép súgó később helyesen leírja, hogy az útvonal és a cím kérése koordinátát küld az Apple-nek. A három szöveg egymásnak ellentmond.

**Miért probléma:** Az 5.1.1 és az 5.1.2 szerint a felhasználót nem lehet félrevezetni arról, hogy az adata elhagyja-e a készüléket. A reviewer az első képernyőt és a Súgót olvassa, majd a térképen útvonalat kér.

**Javítás:** A nyilatkozat és a használati súgó mondja ki külön a kettőt: a naplózott track nem kerül a fejlesztő szerverére; a térkép, a keresés, az útvonal és a cím az Apple szolgáltatásába küldi az ehhez szükséges koordinátát. A Térkép súgó mondatai (`SecondaryScreens.swift` 263–267. sor) ehhez már jó minták. A C2. nyilatkozat ugyanezt a mondatot használja.

**Miért oldja meg:** A felhasználó az engedély előtt azt olvassa, ami a kódban történik. Az Apple-nek küldött kérés ettől még az Apple keretrendszerén megy, a fejlesztő nem kap belőle másolatot, és ezt így is kell leírni.

## High

### H1. Az Elutasítom gomb kilép a folyamatból

**Állapot:** javítva

**Hol:** `gtl/UI/GtlApp.swift` 66. sor, `exit(0)`.

**Probléma:** Az első indítás Elutasítom gombja megszakítja az alkalmazás folyamatát.

**Miért probléma:** A Human Interface Guidelines szerint egy iOS alkalmazás nem léphet ki programból. A review ezt az 2.1 (kész, használható app) és a 4.0 (tervezés) alatt szokta visszaküldeni: a felületen nincs Quit.

**Javítás:** Az Elutasítom ne hívjon `exit`-et. Maradjon a nyilatkozat képernyőn, a gomb legyen inaktív magyarázattal, vagy az app nyíljon meg rögzítés nélkül, amíg a felhasználó el nem fogadja. Az elfogadás továbbra is a `disclaimer` UserDefaults kulcs.

**Miért oldja meg:** A folyamat a rendszeré marad. A nyilatkozat továbbra is kapu a rögzítés előtt, csak nem öli meg az appot.

### H2. Az Always engedély közben a háttér-helymeghatározás nem kapcsol be

**Állapot:** javítva. A `LocationSession` naplózás és Always együttállásakor `CLBackgroundActivitySession`-t tart. Az engedélyváltás ugyanabban a menetben bekapcsolja a háttérfrissítést és a kék jelzőt. When In Use mellett a cím alatti sor kiírja, hogy a zárolás megállítja az új pontokat. A képernyő ébren tartása a Beállítások Rögzítés szakaszában van.

**Hol:** `gtl/Data/LocationSession.swift` 27–36. sor. `gtl/UI/TrackerModel.swift` 261–281. sor és 768–772. sor.

**Probléma:** A `startLogging` csak akkor állítja `allowsBackgroundLocationUpdates` és `showsBackgroundLocationIndicator` értékét igazra, ha az állapot már `.authorizedAlways`. Az Indítás When In Use állapotban meghívja a `requestAlways()`-t, és ugyanabban a lépésben elindítja a munkamenetet. Amikor a felhasználó az Always párbeszédben engedélyez, az `onAuthorization` csak `onTabChange()`-et hív. Naplózás közben az rögtön visszatér, és nem hívja újra a `startLogging`-ot. A háttérkapcsoló így ezen a munkameneten hamis marad. A kék helyjelző sem jelenik meg. A következő Indításnál, ha az Always már megvan, a kapcsoló igen.

**Miért probléma:** Az Info.plist egyetlen háttérmódja a `location` (`gtl/Info.plist` 9–12. sor). A cél-szöveg azt ígéri, hogy a nyomvonal zárolt képernyőn is folyamatos. A 2.5.4 szerint a deklarált háttérmódot a funkciónak használnia kell, és a háttérben futó standard helymeghatározásnál a jelzőnek látszódnia kell. A reviewer az első Indításkor adja meg az Always-t, zárolja a telefont, és a track megáll, jelző nélkül.

**Javítás:** Ha az engedély Always-ra vált, és a munkamenet fut, ugyanaz a két kapcsoló legyen igaz, mint a `startLogging` Always ágában. Amíg az állapot csak When In Use, a felület mondja meg, hogy zárolt képernyőn a rögzítés megáll. A háttérkapcsoló a Stopnál továbbra is hamis legyen, ahogy a `stopLogging` most csinálja (`LocationSession.swift` 38–43. sor).

**Miért oldja meg:** Az első Always engedély ugyanabban a munkamenetben bekapcsolja a háttérrögzítést és a jelzőt. A plistben deklarált mód és a cél-szöveg egyezik a futó viselkedéssel.

### H3. A helyadat adatbázisa benne van a készülék biztonsági mentésében

**Állapot:** javítva. A track adatbázis a mentésben marad, a nyilatkozat ezt kimondja. A térképkönyvtár `isExcludedFromBackup`.

**Hol:** `gtl/Data/TrackDatabase.swift` 40–45. és 82–85. sor. A térképkönyvtár: `gtl/Maps/MapCatalog.swift` 84–88. sor. A projektben nincs `isExcludedFromBackup`.

**Probléma:** Az SQLite fájl és a térképek az Application Supportban vannak, `completeUntilFirstUserAuthentication` védelemmel. Ez a fájlt az első feloldás után olvashatóvá teszi, és az iCloud vagy a Finder mentés alapból viszi. A C2. nyilatkozat azt írja, hogy a mentés ki van kapcsolva. Az iOS binárisban ez a kapcsoló nincs meg.

**Miért probléma:** Az 5.1.1 szerint a pontos hely sorsa legyen leírva. A lap és a bináris most mást mond. A mentés a nyomvonalat, a gyorsulást és a dőlést lemásolja a felhasználó iCloud tárhelyére.

**Javítás:** Két tiszta út van, és a nyilatkozatnak az egyiket kell követnie. Vagy a track adatbázis és az export előtti munkafájl kapja az `isExcludedFromBackup = true` resource értéket, vagy a nyilatkozat mondja ki, hogy a telefon mentése tartalmazza a nyomvonalat. A térképfájl nagy, azt érdemes kizárni a mentésből akkor is, ha a track benne marad.

**Miért oldja meg:** A felhasználó és a reviewer ugyanazt látja a lapon és a fájl tényleges sorsában.

### H4. A térképen lévő OSM-felirat rövidebb, mint amit az ODbL kér

**Állapot:** javítva

**Hol:** `gtl/UI/MapViews.swift` 36. sor. A teljes mondat a névjegyben van: `gtl/UI/SecondaryScreens.swift` 360–362. sor.

**Probléma:** Offline OSM térképnél a képernyőn ez látszik: `© OpenStreetMap`. Az ODbL szerinti, a térképen látható credit: `© OpenStreetMap contributors`.

**Miért probléma:** Az 5.2.1 a harmadik fél jogát kéri számon. Az OSM a produced workön látható hozzárendelést ír elő, nem elég egy másik képernyőn, összecsukott accordionban.

**Javítás:** Az offline OSM felirat legyen `© OpenStreetMap contributors`. Maradjon a térkép sarkában, amíg a letöltött OSM fájl van használatban. A névjegy mondata maradhat.

**Miért oldja meg:** A credit ott van, ahol a térképadat látszik, és a szöveg az OSM által kért forma.

### H5. Az adatvédelmi link a Súgó egy összecsukott során van

**Állapot:** javítva

**Hol:** `gtl/UI/SecondaryScreens.swift` 300–302. sor. A Beállítások űrlapja (`SecondaryScreens.swift` 4–100. sor) és a nyilatkozat (`GtlApp.swift` 46–71. sor) nem tartalmaz linket.

**Probléma:** A link a Súgó accordionjában van, alapból zárva, és a felirata a hosztnév (`lkovari.github.io`), nem az, hogy adatvédelmi nyilatkozat.

**Miért probléma:** Az 5.1.1 a nyilatkozatot az appban könnyen elérhető helyre kéri, az App Store Connect mezője mellett. A reviewer a Beállításokat és az első képernyőt nézi.

**Javítás:** A C2. URL legyen a nyilatkozat képernyőn és a Beállításokban is, a link szövege „Privacy policy” / „Adatvédelmi nyilatkozat”. A Súgó sora megmaradhat.

**Miért oldja meg:** A nyilatkozat az engedély előtt és a beállításokból egy koppintás, a C2. tartalommal együtt az 5.1.1 mindkét felét teljesíti.

## Medium

### M1. Nincs kezelve a csökkentett pontosságú hely

**Állapot:** javítva

**Hol:** `gtl/Data/LocationSession.swift` 12–36. sor. Nincs `NSLocationTemporaryUsageDescriptionDictionary` sem az `gtl/Info.plist` 1–15. sorában, sem a target build beállításaiban (`gtl.xcodeproj/project.pbxproj` 347–357. és 388–398. sor).

**Probléma:** A felhasználó a rendszer párbeszédben választhat hozzávetőleges helyet. A kód az `accuracyAuthorization` értékét nem nézi, és nem kér ideiglenes teljes pontosságot. A munkamenet ilyenkor is elindul.

**Miért probléma:** Egy nyomvonalfelvevő hozzávetőleges fixtel használhatatlan tracket ír. Az 5.1.1 azt várja, hogy a kért pontosság indokolt és kezelt legyen. A felület máshol „Precise location” szöveget tárol, miközben a csökkentett módot elfogadja.

**Javítás:** Info.plist kulcs, például `PreciseRoute`, rövid indokkal mindkét nyelven az `InfoPlist.xcstrings` fájlban. Naplózás előtt, ha az engedély `.reducedAccuracy`, hívás: `requestTemporaryFullAccuracyAuthorization(withPurposeKey:)`. Ha a felhasználó nem ad teljes pontosságot, a rögzítés ne induljon, és a GPS fül mondja meg, hogy a Beállításokban a Pontos hely kell.

**Miért oldja meg:** A track csak akkor íródik, ha a fix vízszintes pontossága a szűrőnek megfelel, és a rendszer párbeszéd indoka egyezik a funkcióval.

### M2. Az Always kérdés előtt nincs saját magyarázat

**Állapot:** javítva

**Hol:** `gtl/UI/TrackerModel.swift` 270–271. sor.

**Probléma:** When In Use után az Indítás azonnal a rendszerszintű Always párbeszédet nyitja. Előtte nincs egy mondat a zárolt képernyőn folytatódó rögzítésről. A cél-szöveg (`InfoPlist.xcstrings` 33–47. sor) önmagában rendben van.

**Miért probléma:** Az 5.1.1(ii) a kérést a használat pillanatához köti, érthető indokkal. Az Always a háttérhely miatt érzékeny. A reviewer gyakran azt nézi, hogy a felhasználó a párbeszéd előtt látja-e, miért kell a „Mindig”.

**Javítás:** When In Use mellett, az első háttérigény előtt egy saját lap: a zárolt képernyős rögzítéshez Always kell, a kék jelző naplózás közben látszik, a Stop leállítja. A `requestAlways()` csak ennek a lapnak a megerősítése után menjen. Ez a H2. javításával együtt megy: a munkamenet háttérkapcsolója az Always megadása után igaz.

**Miért oldja meg:** Az Always kérés egy látható funkcióhoz kötődik, nem egy második, magyarázat nélküli rendszerablak.

### M3. A nagy térképfájl mobilhálózaton, méretellenőrzés nélkül indul

**Állapot:** javítva

**Hol:** `gtl/Maps/MapDownloader.swift` 19–32. és 50–53. sor. A kapu: `gtl/Maps/MapCatalog.swift` 61–72. sor. A gomb: `gtl/UI/SecondaryScreens.swift` 150. sor.

**Probléma:** A háttér `URLSession` alapból engedélyezi a mobilhálózatot (`allowsCellularAccess` nincs hamisra állítva). A `canStart` hívás `contentLength: 0`-val megy, ezért a 2 GB-os plafon és a szabad hely mínusz 64 MB tartalék nem a tényleges fájlméretre fut. 64 MB-nál több szabad helynél a letöltés elindul. Menet közben a megszakítás a leírt bájtok 2 GB-os (OSM) vagy 500 MB-os (Turistautak) plafonjánál van, nem a még szabad helynél. A soron nincs méret és nincs Wi-Fi figyelmeztetés.

**Miért probléma:** Egy országfájl több száz megabájt. A 2.1 a készüléket kitöltő vagy váratlanul nagy letöltést a reviewban hibának veszi, ha a felület nem mondja meg előre.

**Javítás:** A Letöltés előtt a válasz fejléce vagy egy ismert méret alapján a `canStart` a valós hosszt kapja. Ha a szabad hely a tartalékkal együtt nem elég, a gomb ne induljon, magyar és angol hibaüzenettel. Mobilhálózaton egy megerősítés kell, a várható mérettel. A `allowsCellularAccess` maradhat igaz a megerősítés után.

**Miért oldja meg:** A letöltés csak akkor foglal helyet, ha a fájl elfér, és a felhasználó a mobilforgalmat látja, mielőtt elindul.

### M4. A MapLibre licence nincs a névjegyben

**Állapot:** javítva. A feloldott MapLibre 6.31.0 xcframework tartalmaz `PrivacyInfo.xcprivacy` fájlt.

**Hol:** a névjegy `gtl/UI/SecondaryScreens.swift` 332–390. sor. A csomag: `gtl.xcodeproj/project.pbxproj` 534–540. sor, MapLibre 6.31.0.

**Probléma:** Az offline térképet a MapLibre rajzolja. A névjegy az OSM-et, a Turistautak.hu-t és a saját copyrightot írja, a MapLibre copyrightját nem.

**Miért probléma:** A MapLibre BSD licence a bináris terjesztésben kéri a copyright szöveget. Az 5.2.1 ezt a harmadik fél jogán kéri számon, ha a névjegy a többi forrást felsorolja, ezt pedig nem.

**Javítás:** A névjegy kapjon egy MapLibre sort: a projekt neve, a BSD licenc, és a csomagban lévő copyright szöveg. Feltöltés előtt a feloldott xcframework `PrivacyInfo.xcprivacy` fájlja is legyen meg; ha a keretrendszer required-reason API-t használ saját manifest nélkül, az ITMS-91061.

**Miért oldja meg:** A binárisban lévő könyvtár neve és licence ugyanott van, ahol a többi térképforrás.

### M5. A Turistautak felirat csak a nevet mondja

**Állapot:** javítva. A térkép sarka © Turistautak.hu. A névjegy a lapra és a jogi nyilatkozatra hivatkozik. A letöltés bent maradt, mert a feltétel a saját használatra mentést és az egyértelmű hivatkozást kéri.

**Hol:** `gtl/UI/MapViews.swift` 36. sor. A névjegy: `gtl/UI/SecondaryScreens.swift` 372–376. sor.

**Probléma:** Turistautak térképnél a képen `© Turistautak.hu` van. A névjegy azt írja, hogy az adat a Turistautak.hu-tól van, licencmondat nélkül. A letöltés egy fix URL: `https://turistautak.elte.hu/tuhu/tuhu_mapsforge.zip`.

**Miért probléma:** Az 5.2.1 miatt a térképadat csak a jogtulajdonos feltételeivel mehet az appba. Ha a feltétel látható creditet vagy linket kér, a rövid felirat kevés.

**Javítás:** A Turistautak.hu felhasználási feltételeiből a kötelező credit kerüljön a térkép sarkába és a névjegybe, linkkel. Ha a feltétel az appban való megjelenítést nem engedi, ez a letöltés ne legyen a buildben.

**Miért oldja meg:** A review a térképen és a névjegyben ugyanazt a jogalapot látja, amit a forrás kér.

### M6. Az appból nincs támogatás, csak egy tárolólink

**Állapot:** javítva. Az App Store Connect Support URL a nyilatkozat lapja legyen.

**Hol:** `gtl/UI/SecondaryScreens.swift` 345. és 379–388. sor. E-mail csak a C2. weblapon van: `laszlo.kovary@gmail.com`.

**Probléma:** A névjegy a Bitbucket tárolót nyitja. Támogatási cím, e-mail vagy support URL az appban nincs. Az App Store Connect külön Support URL mezőt követel.

**Miért probléma:** Az 1.5 szerint a felhasználónak el kell érnie a fejlesztőt. Üres vagy halott Support URL a beküldést megállítja, akkor is, ha a bináris épül.

**Javítás:** A névjegyben legyen a support cím, ugyanaz, ami az App Store Connect Support URL mezőjébe kerül. A cím válaszoljon, és ne csak a tároló gyökere legyen, ha az nem súgó.

**Miért oldja meg:** A reviewer az appból és a Connect mezőből ugyanahhoz a támogatáshoz jut.

### M7. Elutasított helyengedélynél az Indítás csendben nem csinál semmit

**Állapot:** javítva

**Hol:** `gtl/UI/TrackerModel.swift` 261–280. sor. A GPS fül saját szövege: `gtl/UI/TrackerTabs.swift` 140–144. sor. A `status` mezőt egyetlen nézet sem olvassa.

**Probléma:** Denied vagy restricted állapotban az Indítás a `status` mezőbe ír („Turn on GPS”, „Precise location is required to start logging”), majd visszatér. A GPS fül ehelyett „Waiting for GPS” / „Várakozás a GPS-re” szöveget mutat, amíg nincs fix. A Helyzet beállítások képernyő létezik, de innen nem nyílik meg.

**Miért probléma:** Az 5.1.1 elvárja, hogy elutasított engedélynél az app elmondja, hogyan lehet bekapcsolni. A reviewer gyakran megtagadja a helyet, megnyomja az Indítást, és úgy látja, hogy a gomb halott. Ez 2.1-es „nem működik” jegyzet szokott lenni.

**Javítás:** Denied állapotban a GPS fül a lokalizált mondatot mutassa, és egy gombot a már meglévő Helyzet beállítások képernyőre (`UIApplication.openSettingsURLString`, `SecondaryScreens.swift` 484–497. sor). A `status` mező vagy jelenjen meg, vagy tűnjön el, hogy ne legyen második, láthatatlan állapot.

**Miért oldja meg:** Az elutasítás után a következő lépés a képernyőn van, a rendszer Beállításokban.

## Low

### L1. Két letöltési hiba csak angolul van

**Állapot:** javítva

**Hol:** `gtl/Maps/MapDownloader.swift` 29. és 38. sor. Megjelenítés: `gtl/UI/SecondaryScreens.swift` 121–122. sor.

**Probléma:** „Not enough free space” és „Download address is not allowed” a magyar felületen is angol. A `URLSession` saját hibaüzenete a rendszer nyelvén jön.

**Miért probléma:** A bináris magyarul is lokalizált (`InfoPlist.xcstrings`). Egy piros hiba a lista tetején a 4.0 minőségi jegyzetbe belefér, önmagában ritkán elutasítás.

**Javítás:** Mindkét mondat menjen át az `L10n.text` híváson, magyar párral.

**Miért oldja meg:** A magyar rendszeren a saját hiba is magyar, ahogy a többi gomb.

### L2. A névjegy verziója be van írva

**Állapot:** javítva. A névjegy a `CFBundleShortVersionString` értékét olvassa, a `MARKETING_VERSION` 1.0.1.

**Hol:** `gtl/UI/SecondaryScreens.swift`, az `AboutScreen` „Alkalmazás adatai” kártyája. A projekt verziója: `gtl.xcodeproj/project.pbxproj`, `MARKETING_VERSION = 1.0.1`.

**Probléma:** A névjegy a verziót korábban literálként írta, nem a `CFBundleShortVersionString` értékét olvasta. A beírt szám ráadásul tévesen 2.0.15 volt.

**Miért probléma:** A következő verzióban a névjegy és a build szétcsúszik. Az áruházi verzió a buildből jön, a névjegy mást mutat. Ez 2.3-as pontatlanság, ha a reviewer összeveti.

**Javítás:** A felirat a bundle `CFBundleShortVersionString` és `CFBundleVersion` mezőjéből álljon, a bundle azonosítóval együtt.

**Miért oldja meg:** A névjegy mindig a feltöltött build számát mutatja.

### L3. A névjegy a készülék nevét kéri entitlement nélkül

**Állapot:** nincs javítva

**Hol:** `gtl/UI/SecondaryScreens.swift` 345. sor, `UIDevice.current.name`.

**Probléma:** iOS 16 óta a `name` entitlement nélkül általános nevet ad vissza (`iPhone`), nem a felhasználó által adott nevet. Az entitlement `com.apple.developer.device-information.user-assigned-device-name`.

**Miért probléma:** A sor azt sejteti, hogy a saját készüléknév látszik. Entitlement nélkül ez nem igaz. Az entitlement személyes adat, és külön indok kell hozzá az Apple-nél. Erre a névjegy-sorra nincs szükség.

**Javítás:** A sor kerüljön ki, vagy `UIDevice.current.model` legyen, ami a típust mondja, nem a felhasználó által adott nevet.

**Miért oldja meg:** A névjegy nem ígér olyan adatot, amihez a binárisnak nincs joga.

### L4. Online térképnél üres felirat-chip marad

**Állapot:** nincs javítva

**Hol:** `gtl/UI/MapViews.swift` 36–40. sor.

**Probléma:** Ha nem offline térkép van kint, a szöveg üres, a háttér és a padding megmarad. Egy üres, anyaghatású téglalap ül a sarokban. Az online MapKit a saját jogi jelzését rajzolja, azt nem kell felülírni.

**Miért probléma:** Nem elutasítási ok. A 4.0 alatt egy üres vezérlő zaj a képernyőn, a H4. credit mellett.

**Javítás:** A chip csak akkor legyen a fában, ha az offline felirat nem üres.

**Miért oldja meg:** Online térképnél csak az Apple jelzése látszik. Offline-nál a H4. és az M5. szöveg.

### L5. Az ikon mérete jó, a grafikája pixeles

**Állapot:** nincs javítva

**Hol:** `gtl/Assets.xcassets/AppIcon.appiconset/Contents.json` 1–14. sor, a kép `AppIcon.png`.

**Probléma:** A fájl 1024×1024 PNG, alfa nélkül. Ez a technikai feltétel. A rajz felnagyított, pixeles műholdfotó és út.

**Miért probléma:** Az ikon alfa csatornával vagy lekerekített maszkkal bukik. A pixeles foto önmagában ritkán ITMS hiba, a 2.3 és a 4.0 alatt a listaoldal első benyomása. A `docs/images/app-store/app-icon/app-icon-1024.png` egy élesebb, ugyanerre a jelre épülő 1024-es, alfa nélküli kép.

**Javítás:** Ha ez a jel marad, az `AppIcon.png` cseréje a docs-beli fájlra. Alfa továbbra sem lehet, előre lekerekített sarok sem. A jog a műhold ábrájára a saját grafikáé legyen.

**Miért oldja meg:** A feltöltött ikon éles, a maszkot az Apple teszi rá, és a méret a katalógusban marad.

### L6. A mértékegység nevei csak angolul vannak

**Állapot:** nincs javítva

**Hol:** `gtl/UI/SecondaryScreens.swift` 21–23. sor.

**Probléma:** A Beállítások választója „Metric”, „Imperial”, „ICAO” szöveget mutat magyar rendszeren is.

**Miért probléma:** A többi beállítás `L10n.text`. Ez a 4.0 minőségi jegyzet, nem blokkoló feltétel. Az ICAO maradhat ICAO.

**Javítás:** Metric és Imperial kapjon magyar párt (`Metrikus`, `Angolszász`). Az ICAO marad.

**Miért oldja meg:** A választó nyelve egyezik a képernyő többi feliratával.

### L7. A bundle név `gtl`, és nincs magyarja

**Állapot:** nincs javítva

**Hol:** `gtl/InfoPlist.xcstrings` 21–31. sor.

**Probléma:** A `CFBundleName` értéke `gtl`, állapota `new`, magyar lokalizáció nélkül. A kezdőképernyő neve a `CFBundleDisplayName`, az rendben van: „GPS Track Logger” és „GTL GPS útvonal napló”.

**Miért probléma:** Egyes rendszerfelületek a bundle nevet mutatják. A `gtl` nem a termék neve. Önmagában nem elutasítás.

**Javítás:** A `CFBundleName` legyen „GPS Track Logger”, magyarul „GTL GPS útvonal napló”, a display name-mel együtt.

**Miért oldja meg:** A rendszer és a kezdőképernyő ugyanazt a nevet mutatja.

### L8. Az AccentColor katalógus hiányzik

**Állapot:** nincs javítva

**Hol:** `gtl.xcodeproj/project.pbxproj` 342. és 381. sor, `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor`. Az `gtl/Assets.xcassets` alatt nincs `AccentColor.colorset`.

**Probléma:** A build egy nem létező accent színt kér. A target tintje a kódban a `GtlColor.hudTeal` (`GtlApp.swift` 42. sor).

**Miért probléma:** Archive-nál figyelmeztetés. A reviewt nem ez állítja meg. A hiányzó asset egy felesleges bizonytalanság a katalógusban.

**Javítás:** Vagy egy `AccentColor.colorset` a `#1F8A80` teal színnel, vagy a build beállításból kikerül a nem létező név, és a tint marad a `RootView`-on.

**Miért oldja meg:** A katalógus és a kód ugyanazt a színt nevezi meg, a build nem figyelmeztet hiányzó színre.

### L9. Az Indítás felirata és a mentett útvonal típusa nincs a felhasználó nyelvén

**Állapot:** nincs javítva

**Hol:** `gtl/UI/TrackerTabs.swift` 64. sor. A mentett lista: `gtl/UI/SecondaryScreens.swift` 173. sor. A Súgó magyar szövege Indítást és Leállítást mond: `SecondaryScreens.swift` 235–236. sor.

**Probléma:** A gomb mindkét nyelven „Start” és „Stop”. A mentett útvonal sora a tárolt nyers értéket írja ki (`BICYCLE`, `FOUR_WHEELERS`), pedig a `UsageType.kmlLabel()` (`gtl/Engine/EngineCore.swift` 121–129. sor) és a Beállítások `label` függvénye (`SecondaryScreens.swift` 104–113. sor) már emberi nevet ad. A magyar súgó más igét használ, mint a gomb.

**Miért probléma:** A 4.0 alatt a magyar lokalizáció törik a fő gombon és a listán. A nyers enum név belső azonosító a felületen.

**Javítás:** A gomb `L10n.text("Start", "Indítás")` és `L10n.text("Stop", "Leállítás")`. A lista sora a `kmlLabel()` vagy a Beállítások `label` függvénye legyen, magyar párral, ne a `usageType` nyers szövege. A súgó ugyanazt a szót használja, mint a gomb.

**Miért oldja meg:** A fő művelet és a lista a rendszer nyelvén, olvasható néven jelenik meg. A `docs/images` magyar és angol mentett-útvonal képe ezt a feliratot mutatja; feltöltés előtt a binárisnak egyeznie kell vele.

## Ami ezen az átnézésen megfelel

Ezeket nem kell átalakítani a review miatt.

- A cél-szövegek megvannak, angolul és magyarul: hely használat közben, hely mindig, mozgás (`gtl/InfoPlist.xcstrings` 33–82. sor). A háttérszöveg említi a zárolt képernyőt.
- Az egyetlen háttérmód a location. A háttér-munkamenet és a jelző a naplózás és az Always együttállásakor él, az engedélyváltást is beleértve. A H2 javítva.
- `ITSAppUsesNonExemptEncryption` hamis. A szokásos HTTPS ez alól mentes.
- Nincs követés, nincs reklám-SDK, nincs ATT prompt. A manifest `NSPrivacyTracking` értéke hamis.
- A UserDefaults ok `CA92.1` helyes: csak a saját app beállításai. A fájlidő `C617.1` és a lemezhely `E174.1` a C1 javításában került be.
- iPhone, álló (`TARGETED_DEVICE_FAMILY = 1`). iPad képernyőkép nem kell.
- Az online MapKit a saját jogi jelzését rajzolja. OSM-felirat ott nem kell.
- A névjegy OSM mondata a közreműködőket és az ODbL-t nevezi. A térkép sarokfelirata a H4 szerint `© OpenStreetMap contributors`.
