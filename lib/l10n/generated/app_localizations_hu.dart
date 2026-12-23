// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get appTitle => 'TrueNAS Mobile';

  @override
  String get serversTitle => 'Szerverek';

  @override
  String get serversEmptyTitle => 'Még nincs szerver';

  @override
  String get serversEmptyBody =>
      'Adj hozzá egy TrueNAS szervert (25.04 vagy újabb), hogy kezelhesd.';

  @override
  String get addServer => 'Szerver hozzáadása';

  @override
  String get editServer => 'Szerver szerkesztése';

  @override
  String get edit => 'Szerkesztés';

  @override
  String get delete => 'Törlés';

  @override
  String get cancel => 'Mégse';

  @override
  String get save => 'Mentés';

  @override
  String get retry => 'Újra';

  @override
  String deleteServerTitle(String name) {
    return 'Törlöd ezt: $name?';
  }

  @override
  String get deleteServerBody =>
      'A szerver csak ebből az alkalmazásból törlődik. Magán a szerveren semmi nem változik.';

  @override
  String get fieldName => 'Név';

  @override
  String get fieldNameHint => 'Otthoni NAS';

  @override
  String get fieldAddress => 'Cím';

  @override
  String get fieldAddressHint => 'nas.local vagy https://192.168.1.10';

  @override
  String get alertWasDismissed => 'Riasztás elvetve';

  @override
  String get alertWasRestored => 'Riasztás visszaállítva';

  @override
  String get wolSetUp => 'Wake-on-LAN beállítása';

  @override
  String get wolSection => 'Ébresztés hálózaton (Wake-on-LAN)';

  @override
  String get wolIntro =>
      'Nem kötelező. Egy varázscsomaggal felébreszti ezt a szervert a szerverlistából, ha alszik vagy ki van kapcsolva. A NAS BIOS-ában vagy UEFI-jében be kell kapcsolni a Wake-on-LAN-t.';

  @override
  String get wolMac => 'MAC-cím';

  @override
  String get wolMacHint => 'AA:BB:CC:DD:EE:FF';

  @override
  String get wolMacInvalid =>
      'Adj meg egy MAC-címet, például AA:BB:CC:DD:EE:FF';

  @override
  String get wolBroadcast => 'Szórási cím';

  @override
  String get wolBroadcastHelp =>
      'Üresen 255.255.255.255. Ha a NAS nem ébred fel, használd a hálózatod saját címét, például 192.168.1.255.';

  @override
  String get wolPort => 'Port';

  @override
  String get wolPortInvalid => 'Adj meg egy portot 1 és 65535 között';

  @override
  String get wolFetch => 'MAC-cím lekérése a szervertől';

  @override
  String get wolFetchNone =>
      'A szerver nem jelentett hálózati kártyát MAC-címmel.';

  @override
  String get wolChooseCard => 'Melyik hálózati kártya ébreszti a szervert?';

  @override
  String get wolWake => 'Ébresztés';

  @override
  String wolSent(String name) {
    return 'Az ébresztés elment ide: $name. Egy percbe is telhet, mire elindul.';
  }

  @override
  String wolFailed(String error) {
    return 'Nem sikerült elküldeni az ébresztést: $error';
  }

  @override
  String get fieldUsername => 'Felhasználónév';

  @override
  String get fieldApiKey => 'API-kulcs';

  @override
  String get fieldApiKeyHelp =>
      'A TrueNAS-ban hozhatsz létre egyet: Credentials > Users > API keys.';

  @override
  String get fieldPassword => 'Jelszó';

  @override
  String get authApiKey => 'API-kulcs';

  @override
  String get authPassword => 'Jelszó';

  @override
  String get validationRequired => 'Kötelező';

  @override
  String get validationAddress => 'Adj meg egy gépnevet vagy egy http(s) címet';

  @override
  String get validationApiKeyHttps =>
      'Az API-kulcsokhoz HTTPS kell. A TrueNAS visszavonja a sima HTTP-n küldött kulcsokat.';

  @override
  String get testConnection => 'Kapcsolat tesztelése';

  @override
  String testSucceeded(String hostname, String version) {
    return 'Kapcsolódva: $hostname (TrueNAS $version)';
  }

  @override
  String get connecting => 'Kapcsolódás…';

  @override
  String get certificateTitle => 'Megbízol ebben a tanúsítványban?';

  @override
  String get certificateChangedTitle => 'Megváltozott a tanúsítvány';

  @override
  String get certificateBody =>
      'A szerver tanúsítványát nem olyan kiadó írta alá, amelyben ez az eszköz megbízik. Ez normális a TrueNAS saját aláírású tanúsítványánál. Csak akkor fogadd el, ha az ujjlenyomat egyezik a TrueNAS-ban látottal (Credentials > Certificates).';

  @override
  String get certificateChangedBody =>
      'A szerver tanúsítványa eltér attól, amelyben korábban megbíztál. Ha nem te cserélted le, lehet, hogy valaki lehallgatja a kapcsolatot.';

  @override
  String get certificateSubject => 'Kiállítva neki';

  @override
  String get certificateIssuer => 'Kiállító';

  @override
  String get certificateExpires => 'Lejár';

  @override
  String get certificateFingerprint => 'SHA-256 ujjlenyomat';

  @override
  String get trust => 'Megbízom benne';

  @override
  String get otpTitle => 'Kétlépcsős kód';

  @override
  String get otpBody => 'Írd be a hitelesítő alkalmazás 6 jegyű kódját.';

  @override
  String get otpSubmit => 'Ellenőrzés';

  @override
  String get errorLoginRejected =>
      'A szerver elutasította a bejelentkezést. Ellenőrizd a felhasználónevet és az API-kulcsot vagy jelszót.';

  @override
  String get errorLoginExpired => 'Az API-kulcs vagy a jelszó lejárt.';

  @override
  String get errorUnsupported =>
      'Ez a szerver túl régi. A TrueNAS Mobile-hoz TrueNAS 25.04 vagy újabb kell.';

  @override
  String get errorCertificate =>
      'A tanúsítványt nem fogadtad el, ezért az alkalmazás nem kapcsolódott.';

  @override
  String errorGeneric(String details) {
    return 'Nem sikerült kapcsolódni: $details';
  }

  @override
  String get infoApiVersion => 'API-verzió';

  @override
  String get infoModel => 'Processzor';

  @override
  String get infoCores => 'Processzormagok';

  @override
  String get infoMemory => 'Memória';

  @override
  String get infoUptime => 'Üzemidő';

  @override
  String get infoSignedInAs => 'Bejelentkezve mint';

  @override
  String get errorCancelled => 'A kapcsolódás megszakítva.';

  @override
  String get errorWaitTimeout =>
      'A szerver nem indult el időben. Ellenőrizd, hogy be van-e kapcsolva és elérhető-e a hálózaton, aztán próbáld újra.';

  @override
  String waitShuttingDown(String name) {
    return 'Várakozás: $name leáll…';
  }

  @override
  String waitStarting(String name) {
    return 'Várakozás: $name elindulására…';
  }

  @override
  String get waitHint =>
      'Ez eltarthat pár percig. A szerver magától megnyílik, amint válaszol.';

  @override
  String get waitStop => 'Várakozás leállítása';

  @override
  String get tabDashboard => 'Főoldal';

  @override
  String get tabAlerts => 'Riasztások';

  @override
  String get tabJobs => 'Feladatok';

  @override
  String get cpuTitle => 'Processzor';

  @override
  String cpuTemperature(String temp) {
    return '$temp °C';
  }

  @override
  String get memoryTitle => 'Memória';

  @override
  String get memoryServices => 'Szolgáltatások';

  @override
  String get memoryArc => 'ZFS gyorsítótár';

  @override
  String get networkTitle => 'Hálózat';

  @override
  String get networkIn => 'Be';

  @override
  String get networkOut => 'Ki';

  @override
  String get poolsTitle => 'Poolok';

  @override
  String poolsLoadFailed(String reason) {
    return 'Nem sikerült betölteni a poolokat: $reason';
  }

  @override
  String get poolsEmpty => 'Nincs pool';

  @override
  String poolUsage(String used, String total) {
    return '$used / $total';
  }

  @override
  String get alertsTitle => 'Riasztások';

  @override
  String get alertsNone => 'Nincs aktív riasztás';

  @override
  String alertsCritical(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kritikus',
    );
    return '$_temp0';
  }

  @override
  String alertsWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count figyelmeztetés',
    );
    return '$_temp0';
  }

  @override
  String alertsInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count értesítés',
    );
    return '$_temp0';
  }

  @override
  String get alertsActive => 'Aktív';

  @override
  String get alertsDismissed => 'Elvetett';

  @override
  String get alertDismiss => 'Elvetés';

  @override
  String get alertRestore => 'Visszaállítás';

  @override
  String get alertShowMore => 'Több';

  @override
  String get alertShowLess => 'Kevesebb';

  @override
  String get levelCritical => 'Kritikus';

  @override
  String get levelWarning => 'Figyelmeztetés';

  @override
  String get levelInfo => 'Információ';

  @override
  String get jobsEmpty => 'Nincs friss feladat';

  @override
  String get undo => 'Visszavonás';

  @override
  String get jobsAllHidden => 'Minden friss feladat rejtett típusú';

  @override
  String get jobHideType => 'Ilyen típusú feladatok elrejtése';

  @override
  String jobTypeHidden(String method) {
    return '\"$method\" feladatok elrejtve';
  }

  @override
  String get hiddenJobsTitle => 'Rejtett feladattípusok';

  @override
  String get hiddenJobsHint =>
      'Ezek a típusok nem jelennek meg a Feladatok listában. Az élő folyamatjelzést és az értesítéseket nem érinti.';

  @override
  String get hiddenJobsEmpty =>
      'Nincs rejtett feladattípus. Egy feladat menüjével elrejthetsz egy típust.';

  @override
  String get hiddenJobsShow => 'Megjelenítés';

  @override
  String get hiddenJobsShowAll => 'Mind megjelenítése';

  @override
  String get jobAbort => 'Megszakítás';

  @override
  String get jobAbortTitle => 'Megszakítod ezt a feladatot?';

  @override
  String get jobStateWaiting => 'Várakozik';

  @override
  String get jobStateRunning => 'Fut';

  @override
  String get jobStateSuccess => 'Sikeres';

  @override
  String get jobStateFailed => 'Sikertelen';

  @override
  String get jobStateAborted => 'Megszakítva';

  @override
  String get close => 'Bezárás';

  @override
  String liveFailed(String reason) {
    return 'Nem sikerült élő adatot kérni: $reason. Húzd le a frissítéshez.';
  }

  @override
  String get liveWaiting => 'Várakozás az élő adatokra…';

  @override
  String get systemTitle => 'Rendszer';

  @override
  String get tabStorage => 'Tárhely';

  @override
  String get disksTitle => 'Lemezek';

  @override
  String get disksSubtitle => 'Állapot, hőmérséklet és pooltagság';

  @override
  String get disksEmpty => 'Nincs lemez';

  @override
  String get diskUnused => 'Nincs poolban';

  @override
  String diskPool(String pool) {
    return 'Pool: $pool';
  }

  @override
  String diskSerial(String serial) {
    return 'Sorozatszám: $serial';
  }

  @override
  String get diskSsd => 'SSD';

  @override
  String diskRpm(int rpm) {
    return '$rpm f/perc';
  }

  @override
  String get diskSmartTitle => 'S.M.A.R.T.';

  @override
  String get diskSmartOff =>
      'A S.M.A.R.T. figyelés ki van kapcsolva ennél a lemeznél.';

  @override
  String get diskSmartUnavailable =>
      'Ez a szerver nem ad S.M.A.R.T. tesztadatokat.';

  @override
  String get diskSmartNoTests => 'Még nem futott önteszt.';

  @override
  String get diskSmartLastPassed => 'Az utolsó önteszt sikeres volt';

  @override
  String get diskSmartLastFailed => 'Az utolsó önteszt hibát talált';

  @override
  String get diskSmartLastAborted => 'Az utolsó öntesztet megszakították';

  @override
  String diskSmartRunning(String percent) {
    return '$percent% kész';
  }

  @override
  String get diskSmartRun => 'Teszt indítása';

  @override
  String get diskSmartRunTitle => 'Önteszt indítása';

  @override
  String diskSmartStarted(String test, String disk) {
    return '$test teszt elindult: $disk';
  }

  @override
  String get smartTestShort => 'Rövid';

  @override
  String get smartTestShortHint => 'pár perc';

  @override
  String get smartTestLong => 'Hosszú';

  @override
  String get smartTestLongHint => 'órákig tart';

  @override
  String get smartTestConveyance => 'Szállítási';

  @override
  String get smartTestConveyanceHint => 'pár perc, csak ATA';

  @override
  String get smartTestOffline => 'Offline';

  @override
  String get smartTestOfflineHint => 'csak ATA';

  @override
  String get diskSmartHistory => 'Öntesztek előzményei';

  @override
  String get smartStatusPassed => 'Sikeres';

  @override
  String get smartStatusRunning => 'Fut';

  @override
  String get smartStatusAborted => 'Megszakítva';

  @override
  String get smartStatusFailed => 'Hibás';

  @override
  String diskSmartLifetime(int hours) {
    return '$hours üzemóra után';
  }

  @override
  String diskSmartFirstError(int lba) {
    return 'Az első hiba a(z) $lba. blokknál';
  }

  @override
  String get scrubTitle => 'Scrub';

  @override
  String scrubRunning(String percent) {
    return 'Scrub fut: $percent%';
  }

  @override
  String resilverRunning(String percent) {
    return 'Resilver fut: $percent%';
  }

  @override
  String scrubPaused(String percent) {
    return 'Scrub szüneteltetve $percent%-nál';
  }

  @override
  String scrubFinished(String date, int errors) {
    String _temp0 = intl.Intl.pluralLogic(
      errors,
      locale: localeName,
      other: '$errors hibával',
      zero: 'hiba nélkül',
    );
    return 'Az utolsó scrub $date fejeződött be, $_temp0';
  }

  @override
  String get scrubCanceled => 'Az utolsó scrub le lett állítva';

  @override
  String get scrubNever => 'Még nem futott scrub';

  @override
  String get scrubStart => 'Scrub indítása';

  @override
  String get scrubPause => 'Szünet';

  @override
  String get scrubResume => 'Folytatás';

  @override
  String get scrubStop => 'Leállítás';

  @override
  String get scrubStarted => 'A scrub elindult';

  @override
  String scrubStopTitle(String pool) {
    return 'Leállítod a scrubot ezen: $pool?';
  }

  @override
  String get scrubStopBody =>
      'Az eddigi haladás elvész, és a következő scrub elölről kezdődik.';

  @override
  String get topologyTitle => 'Felépítés';

  @override
  String get vdevGroupData => 'Adat';

  @override
  String get vdevGroupLog => 'Napló';

  @override
  String get vdevGroupCache => 'Gyorsítótár';

  @override
  String get vdevGroupSpare => 'Tartalék';

  @override
  String get vdevGroupSpecial => 'Metaadat';

  @override
  String get vdevGroupDedup => 'Deduplikáció';

  @override
  String vdevErrors(int read, int write, int checksum) {
    return '$read olvasási, $write írási, $checksum ellenőrzőösszeg-hiba';
  }

  @override
  String poolFree(String free) {
    return '$free szabad';
  }

  @override
  String get datasetsTitle => 'Datasetek';

  @override
  String get datasetsEmpty => 'Nincs dataset';

  @override
  String get datasetCreate => 'Dataset létrehozása';

  @override
  String datasetCreated(String name) {
    return 'Létrehozva: $name';
  }

  @override
  String get datasetParent => 'Szülő';

  @override
  String get datasetNameField => 'Név';

  @override
  String get datasetNameInvalid =>
      'Csak betűk, számok, valamint - _ . és : használható';

  @override
  String get datasetTypeFilesystem => 'Dataset';

  @override
  String get datasetTypeVolume => 'Zvol';

  @override
  String get datasetSizeGib => 'Méret (GiB)';

  @override
  String get datasetSizeInvalid => 'Adj meg 0-nál nagyobb méretet';

  @override
  String get datasetUsed => 'Foglalt';

  @override
  String get datasetAvailable => 'Elérhető';

  @override
  String get datasetCompression => 'Tömörítés';

  @override
  String get datasetCompressRatio => 'Tömörítési arány';

  @override
  String get datasetMountpoint => 'Csatolási pont';

  @override
  String get datasetVolsize => 'Zvol mérete';

  @override
  String get datasetEncryption => 'Titkosítás';

  @override
  String get datasetEncrypted => 'Titkosított';

  @override
  String get datasetLocked => 'Titkosított, zárolva';

  @override
  String get datasetNotEncrypted => 'Nem titkosított';

  @override
  String get datasetDelete => 'Dataset törlése';

  @override
  String datasetDeleteTitle(String name) {
    return 'Törlöd ezt: $name?';
  }

  @override
  String get datasetDeleteBody =>
      'Ez véglegesen megsemmisíti a datasetet, a gyermek-dataseteket, valamint az összes pillanatképüket és adatukat. Nem vonható vissza.';

  @override
  String typeNameToConfirm(String name) {
    return 'A megerősítéshez írd be: $name';
  }

  @override
  String datasetDeleted(String name) {
    return 'Törölve: $name';
  }

  @override
  String get snapshotsTitle => 'Pillanatképek';

  @override
  String get snapshotsEmpty => 'Nincs pillanatkép';

  @override
  String get snapshotCreate => 'Pillanatkép készítése';

  @override
  String get snapshotNameField => 'Pillanatkép neve';

  @override
  String get snapshotRecursive => 'Gyermek-datasetekkel együtt';

  @override
  String get snapshotCreated => 'Pillanatkép elkészült';

  @override
  String get snapshotDelete => 'Törlés';

  @override
  String snapshotDeleteTitle(String name) {
    return 'Törlöd a(z) $name pillanatképet?';
  }

  @override
  String get snapshotDeleteBody =>
      'A pillanatkép megsemmisül. Az élő dataset adatait ez nem érinti.';

  @override
  String get snapshotDeleted => 'Pillanatkép törölve';

  @override
  String get snapshotRollback => 'Visszaállítás';

  @override
  String snapshotRollbackTitle(String dataset) {
    return 'Visszaállítod ezt: $dataset?';
  }

  @override
  String snapshotRollbackBody(String name) {
    return 'A dataset visszaáll a(z) $name pillanatkép állapotára. Az azóta történt összes változás elvész.';
  }

  @override
  String snapshotRolledBack(String name) {
    return 'Visszaállítva erre: $name';
  }

  @override
  String snapshotSize(String used, String referenced) {
    return '$used foglalt · $referenced hivatkozott';
  }

  @override
  String get create => 'Létrehozás';

  @override
  String get tabShares => 'Megosztások';

  @override
  String get servicesTitle => 'Szolgáltatások';

  @override
  String get servicesSubtitle =>
      'Indítás, leállítás és automatikus indulás beállítása';

  @override
  String get servicesEmpty => 'Nincs szolgáltatás';

  @override
  String get serviceRunning => 'Fut';

  @override
  String get serviceStopped => 'Leállítva';

  @override
  String get serviceStart => 'Indítás';

  @override
  String get serviceStop => 'Leállítás';

  @override
  String get serviceRestart => 'Újraindítás';

  @override
  String get serviceStartOnBoot => 'Indulás rendszerindításkor';

  @override
  String serviceStopTitle(String name) {
    return 'Leállítod ezt: $name?';
  }

  @override
  String get serviceStopBody =>
      'A szolgáltatást használó kliensek elvesztik a hozzáférést, amíg újra el nem indítod.';

  @override
  String serviceStartedMessage(String name) {
    return '$name fut';
  }

  @override
  String serviceStoppedMessage(String name) {
    return '$name leállítva';
  }

  @override
  String serviceNotRunning(String name) {
    return 'A(z) $name szolgáltatás le van állítva, ezért ezek a megosztások nem érhetők el.';
  }

  @override
  String get smbTitle => 'SMB-megosztások';

  @override
  String get nfsTitle => 'NFS-megosztások';

  @override
  String sharesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count megosztás',
      zero: 'Nincs megosztás',
    );
    return '$_temp0';
  }

  @override
  String get sharesEmpty => 'Még nincs megosztás';

  @override
  String get shareCreate => 'Megosztás hozzáadása';

  @override
  String get shareName => 'Megosztás neve';

  @override
  String get sharePath => 'Mappa';

  @override
  String get shareComment => 'Leírás';

  @override
  String get shareReadOnly => 'Csak olvasható';

  @override
  String get shareBrowsable => 'Látható a hálózat böngészésekor';

  @override
  String get shareEnabled => 'Engedélyezve';

  @override
  String get shareDisabled => 'Letiltva';

  @override
  String get shareLocked => 'A dataset zárolva';

  @override
  String get shareNoDatasets =>
      'Előbb hozz létre egy datasetet. A megosztás mindig egy dataset mappájára mutat.';

  @override
  String get shareCreated => 'Megosztás hozzáadva';

  @override
  String get shareSaved => 'Megosztás mentve';

  @override
  String get shareDelete => 'Megosztás törlése';

  @override
  String shareDeleteTitle(String name) {
    return 'Törlöd a(z) $name megosztást?';
  }

  @override
  String shareDeleteBody(String path) {
    return 'A kliensek többé nem érik el. A(z) $path mappában lévő fájlok megmaradnak.';
  }

  @override
  String get shareDeleted => 'Megosztás törölve';

  @override
  String get nfsAllowedEveryone => 'Bármely gép csatlakozhat';

  @override
  String nfsAllowed(String list) {
    return 'Engedélyezett: $list';
  }

  @override
  String get iscsiTitle => 'iSCSI';

  @override
  String get iscsiTargets => 'Targetek';

  @override
  String get iscsiExtents => 'Extentek';

  @override
  String iscsiSummary(int targets, int extents) {
    return 'Targetek: $targets · Extentek: $extents';
  }

  @override
  String get iscsiEmpty => 'Nincs iSCSI target';

  @override
  String get nvmetTitle => 'NVMe over Fabrics';

  @override
  String nvmetSummary(int count) {
    return 'Alrendszerek: $count';
  }

  @override
  String get nvmetEmpty => 'Nincs NVMe-oF alrendszer';

  @override
  String get nvmetAnyHost => 'Bármely gép csatlakozhat';

  @override
  String get nvmetAllowedHosts => 'Csak az engedélyezett gépek csatlakozhatnak';

  @override
  String get viewOnlyNote =>
      'Egyelőre csak megtekinthető. A módosításhoz használd a TrueNAS webes felületét.';

  @override
  String get tabApps => 'Appok';

  @override
  String get tabMore => 'Továbbiak';

  @override
  String get appsTitle => 'Alkalmazások';

  @override
  String get appsEmpty => 'Nincs telepített alkalmazás';

  @override
  String get vmsTitle => 'Virtuális gépek';

  @override
  String get vmsEmpty => 'Nincs virtuális gép';

  @override
  String get containersTitle => 'Konténerek';

  @override
  String get containersEmpty => 'Nincs konténer';

  @override
  String get stateRunning => 'Fut';

  @override
  String get stateStopped => 'Leállítva';

  @override
  String get stateDeploying => 'Indul';

  @override
  String get stateStopping => 'Leáll';

  @override
  String get stateSuspended => 'Szüneteltetve';

  @override
  String get stateCrashed => 'Összeomlott';

  @override
  String get stateUnknown => 'Ismeretlen';

  @override
  String get actionStart => 'Indítás';

  @override
  String get actionStop => 'Leállítás';

  @override
  String get actionRestart => 'Újraindítás';

  @override
  String get actionPowerOff => 'Kikapcsolás';

  @override
  String get actionUpgrade => 'Frissítés';

  @override
  String get actionDelete => 'Törlés';

  @override
  String actionStarted(String name) {
    return '$name elindítva';
  }

  @override
  String actionStopped(String name) {
    return '$name leállítva';
  }

  @override
  String actionRestarted(String name) {
    return '$name újraindítva';
  }

  @override
  String actionPoweredOff(String name) {
    return '$name kikapcsolva';
  }

  @override
  String actionUpgraded(String name) {
    return '$name frissítve';
  }

  @override
  String actionDeleted(String name) {
    return '$name törölve';
  }

  @override
  String stopTitle(String name) {
    return 'Leállítod ezt: $name?';
  }

  @override
  String startTitle(String name) {
    return 'Elindítod ezt: $name?';
  }

  @override
  String get stopBody => 'Nem érhető el, amíg újra el nem indítod.';

  @override
  String get vmStopBody =>
      'A vendégrendszer leállítási kérést kap. Ha a leállítási időkorláton belül nem áll le, kikapcsoljuk.';

  @override
  String restartTitle(String name) {
    return 'Újraindítod ezt: $name?';
  }

  @override
  String get restartBody =>
      'Az újraindítás alatt egy pillanatig nem érhető el.';

  @override
  String vmPowerOffTitle(String name) {
    return 'Kikapcsolod ezt: $name?';
  }

  @override
  String get vmPowerOffBody =>
      'Ez azonnal megszakítja az áramellátást, mintha kihúznád a dugót. A VM-ben lévő mentetlen munka elveszhet.';

  @override
  String appUpgradeTitle(String name) {
    return 'Frissíted ezt: $name?';
  }

  @override
  String appUpgradeBody(String name, String from, String to) {
    return '$name: $from → $to. Az alkalmazás a frissítés közben újraindul.';
  }

  @override
  String appDeleteTitle(String name) {
    return 'Törlöd ezt: $name?';
  }

  @override
  String get appDeleteBody =>
      'Az alkalmazás, a konténerei és a képfájljai törlődnek. A köteteiben és a gazdagép mappáiban lévő adatok megmaradnak.';

  @override
  String get appUpdateAvailable => 'Frissítés érhető el';

  @override
  String get appActionRequired => 'Figyelmet igényel';

  @override
  String get appImageUpdates => 'Újabb képfájlok érhetők el';

  @override
  String get appVersion => 'Verzió';

  @override
  String get appLatestVersion => 'Legújabb verzió';

  @override
  String get appContainersRunning => 'Futó konténerek';

  @override
  String get appImages => 'Képfájlok';

  @override
  String get appPortals => 'Webes felületek';

  @override
  String get appCustom => 'Egyéni alkalmazás';

  @override
  String get appNotes => 'Jegyzetek';

  @override
  String vmSummary(int vcpus, String memory) {
    return '$vcpus vCPU · $memory';
  }

  @override
  String get containerIsVm => 'Incus VM';

  @override
  String get copied => 'Másolva';

  @override
  String get moreAccounts => 'Fiókok';

  @override
  String get moreSystem => 'Rendszer';

  @override
  String get moreActivity => 'Tevékenység';

  @override
  String get usersTitle => 'Felhasználók';

  @override
  String get usersEmpty =>
      'Még nincs felhasználó. A rendszerfiókok rejtve vannak.';

  @override
  String get usersShowBuiltin => 'Rendszerfiókok megjelenítése';

  @override
  String get userCreate => 'Felhasználó hozzáadása';

  @override
  String get userUsername => 'Felhasználónév';

  @override
  String get userFullName => 'Teljes név';

  @override
  String get userPassword => 'Jelszó';

  @override
  String get userSmb => 'SMB-hozzáférés engedélyezése';

  @override
  String get userUsernameInvalid =>
      'Kisbetűk, számjegyek, - vagy _ használható, betűvel kezdve';

  @override
  String get userPasswordRequired => 'Adj meg egy jelszót';

  @override
  String userCreated(String name) {
    return 'Hozzáadva: $name';
  }

  @override
  String get userWebshare => 'WebShare-hozzáférés engedélyezése';

  @override
  String get userLocked => 'Zárolva';

  @override
  String get userBuiltin => 'Rendszer';

  @override
  String get userLock => 'Zárolás';

  @override
  String get userUnlock => 'Feloldás';

  @override
  String userLockedMessage(String name) {
    return 'Zárolva: $name';
  }

  @override
  String userUnlockedMessage(String name) {
    return 'Feloldva: $name';
  }

  @override
  String userDeleteTitle(String name) {
    return 'Törlöd a(z) $name felhasználót?';
  }

  @override
  String get userDeleteBody =>
      'A fiók és a saját csoportja törlődik. A tulajdonában lévő fájlok a lemezen maradnak.';

  @override
  String userDeleted(String name) {
    return 'Törölve: $name';
  }

  @override
  String get userTwoFactor => 'Kétlépcsős azonosítás';

  @override
  String get groupsTitle => 'Csoportok';

  @override
  String get groupsEmpty =>
      'Még nincs csoport. A rendszercsoportok rejtve vannak.';

  @override
  String get groupCreate => 'Csoport hozzáadása';

  @override
  String get groupName => 'Csoport neve';

  @override
  String groupCreated(String name) {
    return 'Hozzáadva: $name';
  }

  @override
  String groupDeleteTitle(String name) {
    return 'Törlöd a(z) $name csoportot?';
  }

  @override
  String get groupDeleteBody => 'A tagok fiókjai megmaradnak.';

  @override
  String groupDeleted(String name) {
    return 'Törölve: $name';
  }

  @override
  String get userEdit => 'Felhasználó szerkesztése';

  @override
  String userSaved(String name) {
    return 'Mentve: $name';
  }

  @override
  String get userEmail => 'E-mail';

  @override
  String get userNewPassword => 'Új jelszó';

  @override
  String get userNewPasswordHelp => 'Hagyd üresen, ha a jelszó marad';

  @override
  String get userShell => 'Parancsértelmező';

  @override
  String get userSshKey => 'Nyilvános SSH-kulcs';

  @override
  String get userPrimaryGroup => 'Elsődleges csoport';

  @override
  String get userExtraGroups => 'További csoportok';

  @override
  String get userExtraGroupsNone => 'Nincs';

  @override
  String get groupEdit => 'Csoport szerkesztése';

  @override
  String groupSaved(String name) {
    return 'Mentve: $name';
  }

  @override
  String get groupMembersTitle => 'Tagok';

  @override
  String get apiKeysTitle => 'API-kulcsok';

  @override
  String get apiKeysEmpty => 'Még nincs API-kulcs.';

  @override
  String get apiKeyCreate => 'API-kulcs hozzáadása';

  @override
  String get apiKeyName => 'Kulcs neve';

  @override
  String get apiKeyUser => 'Felhasználó';

  @override
  String get apiKeyCreatedTitle => 'Másold ki az API-kulcsot';

  @override
  String get apiKeyCreatedBody =>
      'A kulcs csak most jelenik meg. Tárold biztonságos helyen.';

  @override
  String get apiKeyCopied => 'Vágólapra másolva';

  @override
  String get apiKeyRevoked => 'Visszavonva';

  @override
  String apiKeyExpires(String date) {
    return 'Lejár: $date';
  }

  @override
  String apiKeyCreatedOn(String date) {
    return 'Létrehozva: $date';
  }

  @override
  String apiKeyDeleteTitle(String name) {
    return 'Törlöd a(z) $name API-kulcsot?';
  }

  @override
  String get apiKeyDeleteBody =>
      'Minden, ami ezt a kulcsot használja, elveszti a hozzáférést.';

  @override
  String apiKeyDeleted(String name) {
    return 'Törölve: $name';
  }

  @override
  String get copy => 'Másolás';

  @override
  String get done => 'Kész';

  @override
  String get networkHostname => 'Gépnév';

  @override
  String get networkGateway => 'Alapértelmezett átjáró';

  @override
  String get networkDns => 'DNS-szerverek';

  @override
  String get networkInterfaces => 'Interfészek';

  @override
  String get networkLinkUp => 'Kapcsolat él';

  @override
  String get networkLinkDown => 'Nincs kapcsolat';

  @override
  String get networkDhcp => 'DHCP';

  @override
  String get networkNone => 'Nincs';

  @override
  String get certificatesTitle => 'Tanúsítványok';

  @override
  String get certificatesEmpty => 'Nincs tanúsítvány.';

  @override
  String get certificateExpired => 'Lejárt';

  @override
  String certificateValidUntil(String date) {
    return 'Érvényes eddig: $date';
  }

  @override
  String get updatesTitle => 'Frissítések';

  @override
  String updateCurrent(String version) {
    return 'Jelenlegi verzió: $version';
  }

  @override
  String updateAvailable(String version) {
    return 'Elérhető: $version';
  }

  @override
  String get updateNone => 'A TrueNAS naprakész';

  @override
  String get updateRebootRequired =>
      'Egy frissítés telepítve. A befejezéshez indítsd újra.';

  @override
  String updateCheckFailed(String reason) {
    return 'Nem sikerült ellenőrizni a frissítéseket: $reason';
  }

  @override
  String get updateInstall => 'Telepítés és újraindítás';

  @override
  String updateInstallTitle(String version) {
    return 'Telepíted ezt: $version?';
  }

  @override
  String get updateInstallBody =>
      'A szerver letölti és telepíti a frissítést, majd újraindul. Az újraindítás alatt nem érhető el.';

  @override
  String get updateStarted =>
      'A frissítés elindult. A szerver a végén újraindul.';

  @override
  String get updateReleaseNotes => 'Kiadási megjegyzések';

  @override
  String get bootEnvsTitle => 'Boot környezetek';

  @override
  String get bootEnvActive => 'Jelenleg fut';

  @override
  String get bootEnvNextBoot => 'Következő indításkor';

  @override
  String get bootEnvKept => 'Megtartva';

  @override
  String get bootEnvActivate => 'Használat következő indításkor';

  @override
  String bootEnvActivateTitle(String name) {
    return 'Következő indításkor ezt használja: $name?';
  }

  @override
  String get bootEnvActivateBody =>
      'A szerver a következő újraindítás után ezt a verziót használja.';

  @override
  String get bootEnvKeep => 'Megtartás';

  @override
  String get bootEnvUnkeep => 'Megtartás megszüntetése';

  @override
  String bootEnvDeleteTitle(String name) {
    return 'Törlöd a(z) $name boot környezetet?';
  }

  @override
  String get bootEnvDeleteBody => 'Utána nem térhetsz vissza erre a verzióra.';

  @override
  String get bootEnvChanged => 'Boot környezet frissítve';

  @override
  String get powerReboot => 'Szerver újraindítása';

  @override
  String get powerShutdown => 'Szerver leállítása';

  @override
  String powerRebootTitle(String name) {
    return 'Újraindítod ezt: $name?';
  }

  @override
  String powerShutdownTitle(String name) {
    return 'Leállítod ezt: $name?';
  }

  @override
  String get powerRebootBody =>
      'A szerveren minden, a megosztásokat, alkalmazásokat és VM-eket is beleértve, leáll, amíg vissza nem tér.';

  @override
  String get powerShutdownBody =>
      'A szerveren minden leáll. Az újbóli bekapcsoláshoz fizikai vagy távoli konzolos hozzáférés kell.';

  @override
  String powerRebooting(String name) {
    return '$name újraindul';
  }

  @override
  String powerShuttingDown(String name) {
    return '$name leáll';
  }

  @override
  String get restart => 'Újraindítás';

  @override
  String get shutDown => 'Leállítás';

  @override
  String groupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tag',
      zero: 'Nincs tag',
    );
    return '$_temp0';
  }

  @override
  String get moreTools => 'Eszközök';

  @override
  String get explorerTitle => 'API-böngésző';

  @override
  String get explorerSearch => 'Metódusok keresése';

  @override
  String get explorerNoMatches => 'Nincs találat.';

  @override
  String explorerMethodCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count metódus',
    );
    return '$_temp0';
  }

  @override
  String get explorerJob => 'Feladat';

  @override
  String get explorerReadOnly => 'Csak olvasás';

  @override
  String get explorerNoAuth => 'Nem kell bejelentkezni';

  @override
  String explorerRoles(String roles) {
    return 'Szerepkörök: $roles';
  }

  @override
  String get explorerParameters => 'Paraméterek';

  @override
  String get explorerNoParameters =>
      'Ennek a metódusnak nincsenek paraméterei.';

  @override
  String get explorerSendParam => 'Küldés';

  @override
  String get explorerOptional => 'opcionális';

  @override
  String explorerInvalidJson(String reason) {
    return 'Érvénytelen JSON: $reason';
  }

  @override
  String get explorerInvalidNumber => 'Adj meg egy számot';

  @override
  String get explorerRun => 'Futtatás';

  @override
  String explorerRunTitle(String method) {
    return 'Futtatod ezt: $method?';
  }

  @override
  String get explorerRunBody =>
      'Ez a metódus módosíthat beállításokat vagy adatokat a szerveren.';

  @override
  String get explorerResult => 'Eredmény';

  @override
  String explorerJobRunning(int id) {
    return 'Fut a(z) $id. feladatként…';
  }

  @override
  String get explorerReturns => 'Visszatérési érték';

  @override
  String get explorerFileTransfer =>
      'Ez a metódus fájlt visz át, amire a böngésző még nem képes.';

  @override
  String get explorerCopied => 'Vágólapra másolva';

  @override
  String get explorerUnset => 'Nincs megadva';

  @override
  String get shellTitle => 'Shell';

  @override
  String get shellClosed => 'A shell véget ért.';

  @override
  String get shellReconnect => 'Új shell indítása';

  @override
  String get shellKeyCtrlC => 'Ctrl+C';

  @override
  String get shellKeyEsc => 'Esc';

  @override
  String get shellKeyTab => 'Tab';

  @override
  String get protectionTitle => 'Adatvédelem';

  @override
  String get protectionEmpty => 'Még nincs feladat.';

  @override
  String get protectionSnapshots => 'Időszakos pillanatképek';

  @override
  String get protectionReplication => 'Replikáció';

  @override
  String get protectionCloudSync => 'Felhőszinkronizálás';

  @override
  String get protectionCloudBackup => 'TrueCloud mentés';

  @override
  String get protectionRsync => 'Rsync';

  @override
  String get taskNever => 'Még nem futott';

  @override
  String get taskWaiting => 'Várakozik';

  @override
  String get taskRunning => 'Fut';

  @override
  String taskRunningPercent(int percent) {
    return 'Fut · $percent%';
  }

  @override
  String get taskSuccess => 'Sikeres';

  @override
  String get taskFailed => 'Sikertelen';

  @override
  String get taskHeld => 'Felfüggesztve';

  @override
  String taskLastRun(String date) {
    return 'Utoljára futott: $date';
  }

  @override
  String get taskEnabled => 'Engedélyezve';

  @override
  String get taskRunNow => 'Futtatás most';

  @override
  String runTitle(String name) {
    return 'Futtatod most ezt: $name?';
  }

  @override
  String get taskStop => 'Leállítás';

  @override
  String taskStarted(String name) {
    return 'Elindítva: $name';
  }

  @override
  String get taskStopBody => 'Most leáll, és később újra lehet indítani.';

  @override
  String taskStopped(String name) {
    return 'Leállítva: $name';
  }

  @override
  String taskEnabledMessage(String name) {
    return 'Engedélyezve: $name';
  }

  @override
  String taskDisabledMessage(String name) {
    return 'Letiltva: $name';
  }

  @override
  String taskDeleteTitle(String name) {
    return 'Törlöd a(z) $name feladatát?';
  }

  @override
  String get taskDeleteBody => 'A már elkészült pillanatképek megmaradnak.';

  @override
  String get taskDeleted => 'Feladat törölve';

  @override
  String get snapshotTaskCreate => 'Pillanatkép-feladat hozzáadása';

  @override
  String snapshotTaskCreated(String name) {
    return 'Pillanatkép-feladat hozzáadva ehhez: $name';
  }

  @override
  String get snapshotTaskDataset => 'Dataset';

  @override
  String get snapshotTaskRecursive => 'Gyermek-datasetekkel együtt';

  @override
  String get snapshotTaskSchedule => 'Gyakoriság';

  @override
  String get snapshotTaskKeepFor => 'Megőrzés';

  @override
  String get scheduleHourly => 'Óránként';

  @override
  String get scheduleDaily => 'Minden nap éjfélkor';

  @override
  String get scheduleWeekly => 'Minden vasárnap éjfélkor';

  @override
  String scheduleCustom(String cron) {
    return 'Cron: $cron';
  }

  @override
  String get scheduleCustomChoice => 'Egyéni…';

  @override
  String get cronEditorTitle => 'Egyéni ütemezés';

  @override
  String get cronRepeat => 'Ismétlés';

  @override
  String get cronModeMinutes => 'Néhány percenként';

  @override
  String get cronModeHourly => 'Néhány óránként';

  @override
  String get cronModeDaily => 'Minden nap';

  @override
  String get cronModeWeekly => 'Bizonyos hétköznapokon';

  @override
  String get cronModeMonthly => 'Havonta egyszer';

  @override
  String get cronModeAdvanced => 'Cron-kifejezés';

  @override
  String get cronMinutesBetween => 'Percek két futás között';

  @override
  String get cronHoursBetween => 'Órák két futás között';

  @override
  String get cronAtMinute => 'Hányadik percben';

  @override
  String get cronTimeHour => 'Óra';

  @override
  String get cronTimeMinute => 'Perc';

  @override
  String get cronDayOfMonth => 'A hónap napja';

  @override
  String get cronWeekdays => 'Ezeken a napokon';

  @override
  String get cronPickWeekday => 'Válassz legalább egy napot.';

  @override
  String get cronFieldMinute => 'Perc';

  @override
  String get cronFieldHour => 'Óra';

  @override
  String get cronFieldDom => 'Nap';

  @override
  String get cronFieldMonth => 'Hónap';

  @override
  String get cronFieldDow => 'Hétköznap';

  @override
  String get cronFieldInvalid => 'Érvénytelen';

  @override
  String get cronAdvancedHelp =>
      'A * minden, a */5 minden 5., az 1-5 tartomány, az 1,15 lista. Hétköznapok: 0 vagy 7 a vasárnap.';

  @override
  String scheduleEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count percenként',
      one: 'Minden percben',
    );
    return '$_temp0';
  }

  @override
  String scheduleEveryHours(int count, int minute) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count óránként',
      one: 'Minden órában',
    );
    return '$_temp0, $minute. percben';
  }

  @override
  String scheduleDailyAt(String time) {
    return 'Minden nap $time-kor';
  }

  @override
  String scheduleWeeklyAt(String days, String time) {
    return '$days, $time-kor';
  }

  @override
  String scheduleMonthlyAt(int day, String time) {
    return 'Minden hónap $day. napján, $time-kor';
  }

  @override
  String get snapshotTaskRecursiveLabel => 'gyermek-datasetekkel';

  @override
  String keepHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Megőrzés: $count óra',
    );
    return '$_temp0';
  }

  @override
  String keepDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Megőrzés: $count nap',
    );
    return '$_temp0';
  }

  @override
  String keepWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Megőrzés: $count hét',
    );
    return '$_temp0';
  }

  @override
  String keepMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Megőrzés: $count hónap',
    );
    return '$_temp0';
  }

  @override
  String keepYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Megőrzés: $count év',
    );
    return '$_temp0';
  }

  @override
  String get unitHours => 'Óra';

  @override
  String get unitDays => 'Nap';

  @override
  String get unitWeeks => 'Hét';

  @override
  String get unitMonths => 'Hónap';

  @override
  String get unitYears => 'Év';

  @override
  String get protectionSubtitle =>
      'Pillanatkép-feladatok, replikáció és felhőszinkronizálás';

  @override
  String get protectionAdd => 'Feladat hozzáadása';

  @override
  String get taskDeleteBodyCopies => 'A már átmásolt adatok megmaradnak.';

  @override
  String taskSaved(String name) {
    return 'Mentve: $name';
  }

  @override
  String get replicationNew => 'Új replikációs feladat';

  @override
  String get replicationEdit => 'Replikációs feladat szerkesztése';

  @override
  String get cloudSyncNew => 'Új felhőszinkronizálási feladat';

  @override
  String get cloudSyncEdit => 'Felhőszinkronizálási feladat szerkesztése';

  @override
  String get taskNameLabel => 'Név';

  @override
  String get directionLabel => 'Irány';

  @override
  String get replicationPush => 'Küldés: erről a szerverről';

  @override
  String get replicationPull => 'Lekérés: egy másik szerverről';

  @override
  String get replicationTransport => 'Cél';

  @override
  String get transportLocal => 'Egy másik pool ezen a szerveren';

  @override
  String get transportSsh => 'Egy másik szerver SSH-n keresztül';

  @override
  String get transportNetcat => 'Egy másik szerver SSH-n és netcaten keresztül';

  @override
  String get replicationSshConnection => 'SSH-kapcsolat';

  @override
  String get replicationNoSshConnections =>
      'Még nincs SSH-kapcsolat. Adj hozzá egyet a TrueNAS webes felületén a Credentials alatt.';

  @override
  String get replicationSources => 'Forrás-datasetek';

  @override
  String get replicationSourcesHint => 'Többet vesszővel válassz el';

  @override
  String get replicationTarget => 'Cél-dataset';

  @override
  String get pickDataset => 'Válassz datasetet';

  @override
  String get replicationSnapshotTasks => 'Ezek pillanatképeinek küldése';

  @override
  String get replicationNoSnapshotTasks =>
      'Nincs időszakos pillanatkép-feladat. A pillanatképek név alapján lesznek kiválasztva.';

  @override
  String get replicationNamingSchema => 'Pillanatképnév-minta';

  @override
  String get replicationNamingSchemaHint =>
      'Például auto-%Y-%m-%d_%H-%M. Többet vesszővel elválasztva adhatsz meg.';

  @override
  String get replicationExtraNamingSchema => 'További névminta (nem kötelező)';

  @override
  String replicationNameRegex(String regex) {
    return 'A pillanatképek a(z) $regex minta alapján választódnak ki. Ezt a TrueNAS webes felületén módosíthatod.';
  }

  @override
  String get replicationAuto => 'Automatikus futtatás';

  @override
  String get replicationAfterSnapshots =>
      'Közvetlenül a pillanatkép-feladat után';

  @override
  String get replicationRetention => 'Pillanatképek megőrzése a célon';

  @override
  String get retentionSource => 'Ugyanúgy, mint a forráson';

  @override
  String get retentionCustom => 'Megadott ideig';

  @override
  String get retentionNone => 'Örökre';

  @override
  String get cloudSyncDescription => 'Leírás';

  @override
  String get cloudSyncCredential => 'Felhő-hitelesítő adat';

  @override
  String get cloudSyncNoCredentials =>
      'Még nincs felhő-hitelesítő adat. Adj hozzá egyet a TrueNAS webes felületén a Credentials alatt.';

  @override
  String get cloudSyncBucket => 'Bucket';

  @override
  String get cloudSyncBucketHint =>
      'Hagyd üresen bucket nélküli szolgáltatóknál';

  @override
  String get cloudSyncFolder => 'Távoli mappa';

  @override
  String get cloudSyncPath => 'Helyi mappa';

  @override
  String get cloudSyncPathHint => 'Egy /mnt alatti mappa';

  @override
  String get cloudSyncPathInvalid => 'Válassz egy /mnt alatti mappát';

  @override
  String get cloudSyncPush => 'Küldés: feltöltés a felhőbe';

  @override
  String get cloudSyncPull => 'Lekérés: letöltés a felhőből';

  @override
  String get transferModeLabel => 'Átviteli mód';

  @override
  String get transferCopy => 'Új és módosult fájlok másolása';

  @override
  String get transferSync => 'Tükrözés, a forrásból hiányzó fájlok törlésével';

  @override
  String get transferMove => 'Áthelyezés, a fájlok törlésével a forrásból';

  @override
  String get showSecret => 'Megjelenítés';

  @override
  String get hideSecret => 'Elrejtés';

  @override
  String get clearSearch => 'Keresés törlése';

  @override
  String get shellKeyUp => 'Fel nyíl';

  @override
  String get shellKeyDown => 'Le nyíl';

  @override
  String get shellKeyLeft => 'Bal nyíl';

  @override
  String get shellKeyRight => 'Jobb nyíl';

  @override
  String get shellNoContainers =>
      'Ennek az alkalmazásnak nincs futó konténere, amiben shellt lehetne nyitni.';

  @override
  String get shellPickContainer => 'Shell megnyitása itt';

  @override
  String get rsyncNew => 'Új rsync feladat';

  @override
  String get rsyncEdit => 'Rsync feladat szerkesztése';

  @override
  String get rsyncUser => 'Futtató felhasználó';

  @override
  String get rsyncUserHint =>
      'Helyi felhasználó; mentett kapcsolat nélküli SSH esetén saját SSH-kulcs kell neki';

  @override
  String get rsyncPush => 'Küldés: másolás a távoli gépre';

  @override
  String get rsyncPull => 'Lekérés: másolás a távoli gépről';

  @override
  String get rsyncMode => 'Kapcsolódás módja';

  @override
  String get rsyncModeSsh => 'SSH';

  @override
  String get rsyncModeModule => 'Rsync démon modul';

  @override
  String get rsyncManualHost => 'Gép megadása kézzel';

  @override
  String get rsyncHost => 'Távoli gép';

  @override
  String get rsyncPort => 'SSH-port';

  @override
  String get rsyncModule => 'Modul neve';

  @override
  String get rsyncRemotePath => 'Távoli útvonal';

  @override
  String get rsyncDelete => 'A forrásból hiányzó fájlok törlése';

  @override
  String get cloudBackupNew => 'Új TrueCloud mentési feladat';

  @override
  String get cloudBackupEdit => 'TrueCloud mentési feladat szerkesztése';

  @override
  String get cloudBackupPassword => 'Tároló jelszava';

  @override
  String get cloudBackupPasswordHint =>
      'Ez titkosítja a mentéseket. Őrizd meg: nélküle nem állíthatók vissza.';

  @override
  String get cloudBackupPasswordKeep =>
      'Hagyd üresen a jelenlegi jelszó megtartásához';

  @override
  String get cloudBackupKeepLast => 'Megőrzött mentések száma';

  @override
  String get dashboardConnected => 'Csatlakozva';

  @override
  String get fieldPasswordKeep =>
      'Hagyd üresen a mentett jelszó megtartásához, vagy írj be egy újat a lecseréléséhez.';

  @override
  String get fieldApiKeyKeep =>
      'Hagyd üresen a mentett API-kulcs megtartásához, vagy illessz be egy újat a lecseréléséhez.';

  @override
  String get tabSharesShort => 'Megosztás';

  @override
  String shellFallback(String shell) {
    return 'Ez a shell nincs a konténerben. Helyette ezt próbálom: $shell.';
  }

  @override
  String serversCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szerver',
      one: '1 szerver',
    );
    return '$_temp0';
  }

  @override
  String get shellPaste => 'Beillesztés';

  @override
  String get shellCopied => 'Vágólapra másolva';

  @override
  String leaveServerTitle(String name) {
    return 'Lecsatlakozol erről: $name?';
  }

  @override
  String get leaveServerBody =>
      'Visszalépsz a szerverekhez, és ez a kapcsolat bezárul, vele együtt a rajta nyitott shellek és képernyők is.';

  @override
  String get leaveServerConfirm => 'Lecsatlakozás';

  @override
  String get leaveServerStay => 'Maradok';

  @override
  String get settingsTitle => 'Alkalmazás beállításai';

  @override
  String get settingsAppearance => 'Megjelenés';

  @override
  String get settingsTheme => 'Téma';

  @override
  String get settingsSystemDefault => 'Mint az eszköz';

  @override
  String get themeLight => 'Világos';

  @override
  String get themeDark => 'Sötét';

  @override
  String get settingsLanguage => 'Nyelv';

  @override
  String get settingsGeneral => 'Általános';

  @override
  String get settingsHaptics => 'Rezgő visszajelzés';

  @override
  String get settingsHapticsHint =>
      'Apró rezgések frissítéskor, fülváltáskor és megerősítéskor';

  @override
  String get settingsConfirmLeave => 'Rákérdezés bezárás előtt';

  @override
  String get settingsConfirmLeaveHint =>
      'Megerősítést kér, mielőtt kilépsz egy megnyitott szerverből vagy shellből';

  @override
  String get settingsShell => 'Shell';

  @override
  String get settingsShellFontSize => 'Betűméret';

  @override
  String get settingsShellKeys => 'Extra billentyűk';

  @override
  String get settingsShellKeysHint =>
      'Esc, Tab, Ctrl+C és nyilak a terminál alatt';

  @override
  String get settingsNotifications => 'Értesítések';

  @override
  String get settingsAlertNotifications => 'Riasztási értesítések';

  @override
  String get settingsAlertNotificationsHintIos =>
      'A háttérben ellenőrzi a szervereidet, és értesít az új riasztásokról. Az iOS dönti el, mikor fut az ellenőrzés, ezért késhet, és leáll, ha kisöpröd az appot.';

  @override
  String get settingsAlertNotificationsHintAndroid =>
      'A háttérben kb. 15 percenként ellenőrzi a szervereidet, és értesít az új riasztásokról.';

  @override
  String get settingsAlertKinds => 'Riasztástípusok';

  @override
  String settingsAlertKindsMuted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ki',
      zero: 'Mind be',
    );
    return '$_temp0';
  }

  @override
  String get alertKindsTitle => 'Riasztástípusok';

  @override
  String get alertKindsHint =>
      'Kapcsold ki azokat a riasztástípusokat, amikről nem kérsz értesítést. A Riasztások listában továbbra is látszanak.';

  @override
  String get alertKindsEmpty =>
      'A riasztástípusok egy szerver első háttérellenőrzése után jelennek meg itt.';

  @override
  String get alertKindsSearch => 'Keresés';

  @override
  String get alertKindsOther => 'Egyéb';

  @override
  String get alertMuteKind => 'Ne értesítsen erről a típusról';

  @override
  String get alertUnmuteKind => 'Értesítsen újra erről a típusról';

  @override
  String alertKindMuted(String kind) {
    return 'Nincs több értesítés ebből: \"$kind\"';
  }

  @override
  String alertKindUnmuted(String kind) {
    return 'Újra értesítést kapsz ebből: \"$kind\"';
  }

  @override
  String get settingsAlertLevel => 'Értesítés ettől';

  @override
  String get settingsAlertLevelCritical => 'Kritikus riasztások';

  @override
  String get settingsAlertLevelWarning => 'Figyelmeztetések és kritikusak';

  @override
  String get settingsAlertPermissionDenied =>
      'Az értesítések ki vannak kapcsolva ennél az appnál. Először engedélyezd őket a telefon beállításaiban.';

  @override
  String get settingsAlertScheduleFailed =>
      'A telefon nem indította el a háttérellenőrzést. Próbáld újra egy pillanat múlva.';

  @override
  String get alertNotificationChannel => 'Riasztások';

  @override
  String get alertNotificationChannelDescription =>
      'Új riasztások a TrueNAS szervereidről';

  @override
  String alertNotificationMany(int count) {
    return '$count új riasztás';
  }

  @override
  String get settingsJobNotifications => 'Befejezett feladatok';

  @override
  String get settingsJobNotificationsHint =>
      'Értesítést kérek, ha egy scrub, replikáció vagy felhőszinkron befejeződik vagy hibával leáll';

  @override
  String get jobNotificationChannel => 'Befejezett feladatok';

  @override
  String get jobNotificationChannelDescription =>
      'Befejezett vagy hibával leállt scrubok, replikációk és felhőszinkronok';

  @override
  String jobNotificationDone(String what) {
    return '$what befejeződött';
  }

  @override
  String jobNotificationFailed(String what) {
    return '$what hibával leállt';
  }

  @override
  String jobNotificationFailedWithError(String what, String error) {
    return '$what hibával leállt: $error';
  }

  @override
  String jobNotificationMany(int count) {
    return '$count feladat befejeződött';
  }

  @override
  String jobNotificationManyFailed(int count, int failed) {
    return '$count feladat befejeződött, ebből $failed hibával';
  }

  @override
  String get settingsSecurity => 'Biztonság';

  @override
  String get settingsAppLock => 'Alkalmazászár';

  @override
  String get settingsAppLockHintFace =>
      'Face ID-t vagy az eszköz kódját kéri az app megnyitásakor és a háttérből való visszatéréskor.';

  @override
  String get settingsAppLockHintFingerprint =>
      'Ujjlenyomatot vagy az eszköz kódját kéri az app megnyitásakor és a háttérből való visszatéréskor.';

  @override
  String get settingsAppLockHintOther =>
      'Biometrikus azonosítást vagy az eszköz kódját kéri az app megnyitásakor és a háttérből való visszatéréskor.';

  @override
  String get appLockReason => 'A TrueNAS Mobile feloldása';

  @override
  String get appLockChangeReason =>
      'Erősítsd meg, hogy te vagy az, az alkalmazászár módosításához';

  @override
  String get appLockTitle => 'A TrueNAS Mobile zárolva van';

  @override
  String get appLockFailed => 'Nem sikerült a feloldás. Próbáld újra.';

  @override
  String get appLockUnlock => 'Feloldás';

  @override
  String get settingsCertificates => 'Megbízható tanúsítványok';

  @override
  String get settingsCertificatesEmpty =>
      'Nincs megbízhatónak jelölt tanúsítvány. Az önaláírt tanúsítvány, amelyet egy szerverhez elfogadsz, itt fog megjelenni.';

  @override
  String get settingsCertificateForget => 'Elfelejtés';

  @override
  String settingsCertificateForgetTitle(String name) {
    return 'Elfeledteted ennek a tanúsítványát: $name?';
  }

  @override
  String get settingsCertificateForgetBody =>
      'A következő csatlakozáskor újra megkérdezzük, megbízol-e benne.';

  @override
  String get settingsAbout => 'Névjegy';

  @override
  String get settingsVersion => 'Verzió';

  @override
  String get settingsLicences => 'Nyílt forráskódú licencek';

  @override
  String get settingsSource => 'Forráskód';

  @override
  String get settingsPrivacyPolicy => 'Adatvédelmi irányelvek';

  @override
  String get shellLeaveTitle => 'Bezárod a shellt?';

  @override
  String get shellLeaveBody => 'Ami benne fut, az leáll.';

  @override
  String get shellLeaveConfirm => 'Shell bezárása';

  @override
  String get settingsUpdates => 'Frissítések';

  @override
  String get settingsCheckUpdates => 'Keresés induláskor';

  @override
  String get settingsCheckUpdatesHint =>
      'Induláskor megnézi a GitHubon, van-e újabb kiadás. Mást nem küld el.';

  @override
  String get settingsCheckNow => 'Frissítések keresése';

  @override
  String get settingsReleaseNotes => 'Kiadási megjegyzések';

  @override
  String get appUpdateTitle => 'Szoftverfrissítés';

  @override
  String get appUpdateChecking => 'Frissítések keresése…';

  @override
  String get appUpdateUpToDateTitle => 'A legfrissebb verziót használod';

  @override
  String appUpdateUpToDateBody(String version) {
    return 'A TrueNAS Mobile $version a legújabb kiadás.';
  }

  @override
  String get appUpdateNoReleases => 'Még nem jelent meg kiadás.';

  @override
  String appUpdateAvailableTitle(String version) {
    return 'Elérhető a $version verzió';
  }

  @override
  String appUpdateAvailableBody(String current) {
    return 'Jelenleg a $current verzió van telepítve.';
  }

  @override
  String appUpdateReleased(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Megjelent: $dateString';
  }

  @override
  String get appUpdateDownload => 'Letöltés és telepítés';

  @override
  String get appUpdateOpenRelease => 'Kiadás oldalának megnyitása';

  @override
  String get appUpdateViewOnGitHub => 'Megnyitás a GitHubon';

  @override
  String get appUpdateSkip => 'Verzió kihagyása';

  @override
  String get appUpdateSkippedNote =>
      'Kihagytad ezt a verziót, ezért induláskor nem ajánljuk fel.';

  @override
  String get appUpdateUnskip => 'Mégsem hagyom ki';

  @override
  String get appUpdateLater => 'Később';

  @override
  String get appUpdateViewUpdate => 'Részletek';

  @override
  String get appUpdatePromptTitle => 'Frissítés érhető el';

  @override
  String appUpdatePromptBody(String version, String current) {
    return 'Elérhető a $version verzió. Jelenleg a $current van telepítve.';
  }

  @override
  String get appUpdateDownloading => 'Letöltés…';

  @override
  String appUpdateDownloadingPercent(int percent) {
    return 'Letöltés… $percent%';
  }

  @override
  String get appUpdateInstalling => 'A telepítő megnyitása…';

  @override
  String get appUpdateWhatsNew => 'Újdonságok';

  @override
  String get appUpdateNoNotes => 'Ehhez a kiadáshoz nincs leírás.';

  @override
  String get appUpdateAllNotes => 'Minden kiadási megjegyzés';

  @override
  String get appUpdateCheckFailed =>
      'Nem sikerült frissítést keresni. Ellenőrizd a kapcsolatot, és próbáld újra.';

  @override
  String get appUpdateRateLimited =>
      'A GitHub korlátozza a kéréseket erről a hálózatról. Próbáld később.';

  @override
  String get appUpdateErrNoApk =>
      'Ehhez a kiadáshoz nincs a telefonodnak megfelelő APK. Nyisd meg a kiadás oldalát, és onnan töltsd le.';

  @override
  String get appUpdateErrDownload =>
      'A letöltés nem sikerült. Ellenőrizd a kapcsolatot, és próbáld újra.';

  @override
  String get appUpdateErrDamaged => 'A letöltött fájl sérült. Próbáld újra.';

  @override
  String get appUpdateErrInstall => 'Nem sikerült megnyitni a telepítőt.';

  @override
  String get appUpdatePermissionTitle =>
      'Frissítések telepítésének engedélyezése';

  @override
  String get appUpdatePermissionBody =>
      'Az Android engedélyt kér, mielőtt egy app frissítést telepíthet. Nyisd meg a beállításokat, engedélyezd a TrueNAS Mobile számára, majd térj vissza, és koppints újra a Letöltés és telepítés gombra.';

  @override
  String get appUpdateOpenSettings => 'Beállítások megnyitása';

  @override
  String appsUpdatesAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alkalmazáshoz van frissítés',
    );
    return '$_temp0';
  }

  @override
  String get appsUpdateAll => 'Összes frissítése';

  @override
  String appsUpdateAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alkalmazás frissítése?',
    );
    return '$_temp0';
  }

  @override
  String get appsUpdateAllBody =>
      'A TrueNAS maga frissíti ezeket az alkalmazásokat egymás után, és mindegyik újraindul a frissítés közben. Akkor is folytatja, ha bezárod az alkalmazást.';

  @override
  String get appsUpdateAllLeave =>
      'A TrueNAS akkor is folytatja, ha elhagyod ezt a képernyőt vagy bezárod az alkalmazást.';

  @override
  String appsBulkRunning(String action, int done, int total) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'upgrade': 'Frissítés',
      'start': 'Indítás',
      'stop': 'Leállítás',
      'restart': 'Újraindítás',
      'other': 'Művelet',
    });
    return '$_temp0 a szerveren: $done/$total kész';
  }

  @override
  String appsBulkRunningNoCount(String action, int total) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'upgrade': 'Frissítés',
      'start': 'Indítás',
      'stop': 'Leállítás',
      'restart': 'Újraindítás',
      'other': 'Művelet',
    });
    return '$_temp0 a szerveren: $total alkalmazás';
  }

  @override
  String appsBulkDone(int count, String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'upgrade': 'frissítve',
      'start': 'elindítva',
      'stop': 'leállítva',
      'restart': 'újraindítva',
      'other': 'kész',
    });
    return '$count alkalmazás $_temp0';
  }

  @override
  String appsBulkPartial(int done, int total, String failed, String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'upgrade': 'frissítve',
      'start': 'elindítva',
      'stop': 'leállítva',
      'restart': 'újraindítva',
      'other': 'kész',
    });
    String _temp1 = intl.Intl.selectLogic(action, {
      'upgrade': 'Nem frissült',
      'start': 'Nem indult el',
      'stop': 'Nem állt le',
      'restart': 'Nem indult újra',
      'other': 'Sikertelen',
    });
    return '$done/$total alkalmazás $_temp0. $_temp1: $failed';
  }

  @override
  String get appsSelect => 'Kijelölés';

  @override
  String get appsSelectAll => 'Mind kijelölése';

  @override
  String appsSelectedCount(int count) {
    return '$count kijelölve';
  }

  @override
  String get appsBulkUpdate => 'Frissítés';

  @override
  String appsBulkStopTitle(int count) {
    return '$count alkalmazás leállítása?';
  }

  @override
  String get appsBulkStopBody =>
      'Nem érhetők el, amíg újra el nem indítod őket.';

  @override
  String appsBulkRestartTitle(int count) {
    return '$count alkalmazás újraindítása?';
  }

  @override
  String get appsBulkRestartBody =>
      'Az újraindítás alatt egy pillanatig nem érhetők el.';

  @override
  String get settingsLanguageSystemHint =>
      'Megnyitja az alkalmazás nyelvi oldalát a telefon beállításaiban';

  @override
  String get settingsLanguageOpenFailed =>
      'Nem sikerült megnyitni a telefon beállításait.';

  @override
  String get settingsStartup => 'Indításkor';

  @override
  String get settingsDefaultServer => 'Alapértelmezett szerver';

  @override
  String get settingsDefaultServerNone =>
      'Egyik sem, a szerverlista jelenik meg';

  @override
  String get serverDefaultBadge => 'Alapértelmezett';

  @override
  String get settingsLiveJobs => 'Élő feladatkövetés';

  @override
  String get settingsLiveJobsHint =>
      'Scrubok, replikációk és frissítések a zárolt képernyőn és az értesítések között';

  @override
  String get jobKindScrub => 'Scrub';

  @override
  String get jobKindReplication => 'Replikáció';

  @override
  String get jobKindAppUpdate => 'Alkalmazásfrissítés';

  @override
  String get jobKindCloudSync => 'Felhőszinkron';

  @override
  String get jobKindCloudBackup => 'Felhős mentés';

  @override
  String get jobKindRsync => 'Rsync feladat';

  @override
  String get jobKindSystemUpdate => 'Rendszerfrissítés';

  @override
  String get jobsStale => 'Nem frissül, nyisd meg az alkalmazást';

  @override
  String get jobsConnectionLost =>
      'A kapcsolat megszakadt, az állapot lehet, hogy elavult';

  @override
  String get jobsChannelName => 'Feladatok állapota';

  @override
  String get jobsChannelDescription =>
      'Scrubok, replikációk és frissítések előrehaladása';

  @override
  String get serversLoadErrorTitle => 'Nem olvashatók a mentett szerverek';

  @override
  String get serversLoadErrorBody =>
      'Semmi nem törlődött. A telefon biztonságos tárolója nem válaszolt. Próbáld újra; ha tartósan nem megy, töröld a listát, és add hozzá újra a szervereket.';

  @override
  String get serversClearAction => 'Mentett szerverek törlése';

  @override
  String get serversClearTitle => 'Törlöd a mentett szervereket?';

  @override
  String get serversClearBody =>
      'Minden ebben az alkalmazásban mentett szerver törlődik belőle. Magukon a szervereken semmi nem változik.';

  @override
  String get serversClearConfirm => 'Törlés';

  @override
  String serverSaveFailed(String error) {
    return 'A szervert nem sikerült elmenteni: $error';
  }

  @override
  String get settingsLiveJobsNoExtension =>
      'Az alkalmazás ezen példányában nincs zárolt képernyős bővítmény (az oldalbetöltő eszköz eltávolította), ezért a feladatok csak az alkalmazásban látszanak';

  @override
  String get settingsLiveJobsDisabled =>
      'Az élő tevékenységek ki vannak kapcsolva az alkalmazásnak az iOS Beállításokban';

  @override
  String get jobsDismiss => 'Elrejtés';

  @override
  String jobsRunningCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count feladat fut',
      one: '1 feladat fut',
    );
    return '$_temp0';
  }

  @override
  String get snapshotsBrowse => 'Böngészés, visszaállítás és klónozás';

  @override
  String get snapshotsSearch => 'Pillanatképek keresése';

  @override
  String get snapshotsNoMatch => 'Nincs találat';

  @override
  String snapshotsSummary(int count, String used) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pillanatkép',
      one: '1 pillanatkép',
    );
    return '$_temp0 · $used foglalt';
  }

  @override
  String get snapshotSort => 'Rendezés';

  @override
  String get snapshotSortNewest => 'Legújabb elöl';

  @override
  String get snapshotSortOldest => 'Legrégebbi elöl';

  @override
  String get snapshotSortName => 'Név';

  @override
  String get snapshotSortSize => 'Méret (foglalt)';

  @override
  String snapshotRollbackNewer(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ez a(z) $count újabb pillanatkép megsemmisül:',
      one: 'Ez az újabb pillanatkép megsemmisül:',
    );
    return '$_temp0';
  }

  @override
  String snapshotRollbackMore(int count) {
    return 'és még $count';
  }

  @override
  String get snapshotRollbackClones =>
      'A pillanatképek klónjainak is megsemmisítése';

  @override
  String get snapshotRollbackForce => 'Leválasztás kényszerítése';

  @override
  String get snapshotClone => 'Klónozás';

  @override
  String snapshotCloneTitle(String name) {
    return '$name klónozása';
  }

  @override
  String get snapshotCloneBody =>
      'Új datasetet hoz létre a pillanatkép másolataként. Amíg nem változik, nem foglal helyet.';

  @override
  String get snapshotCloneTarget => 'Új dataset';

  @override
  String snapshotCloneInvalid(String pool) {
    return 'Adj meg egy útvonalat a(z) $pool poolon belül, pl. $pool/masolat';
  }

  @override
  String snapshotCloned(String name) {
    return 'Létrehozva: $name';
  }

  @override
  String get historyTitle => 'Előzmények';

  @override
  String get historyRangeHour => 'Óra';

  @override
  String get historyRangeDay => 'Nap';

  @override
  String get historyRangeWeek => 'Hét';

  @override
  String get historyRangeMonth => 'Hónap';

  @override
  String get historyCpuTemperature => 'CPU hőmérséklete';

  @override
  String get historyInterface => 'Interfész';

  @override
  String get historyDisk => 'Lemez';

  @override
  String get historyDiskTemperature => 'Lemez hőmérséklete';

  @override
  String get historyArc => 'ZFS gyorsítótár (ARC)';

  @override
  String get historyNoData => 'Ebben az időszakban még nincs adat.';

  @override
  String historyStats(String average, String peak) {
    return 'Átlag $average · csúcs $peak';
  }

  @override
  String get historyUnavailable => 'A szerver nem ad előzményadatokat.';

  @override
  String get historyChartFailed => 'Nem sikerült betölteni a diagramot.';

  @override
  String get homeWidgetPools => 'Tárolók';

  @override
  String get homeWidgetSystem => 'Rendszer';

  @override
  String get homeWidgetAlerts => 'Riasztások';

  @override
  String get homeWidgetCpu => 'CPU';

  @override
  String get homeWidgetMemory => 'RAM';

  @override
  String get homeWidgetUpdated => 'Frissítve';

  @override
  String get homeWidgetUnreachable => 'A szerver nem érhető el';

  @override
  String get homeWidgetSetup => 'Nyisd meg a TrueNAS Mobile-t a beállításhoz';

  @override
  String get homeWidgetNoData => 'Még nincs adat. Nyisd meg az alkalmazást.';

  @override
  String get homeWidgetNoPools => 'Nincs tároló';

  @override
  String get homeWidgetPoolsOk => 'Minden tároló rendben';

  @override
  String homeWidgetPoolsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tároló figyelmet igényel',
    );
    return '$_temp0';
  }

  @override
  String get homeWidgetAlertsNone => 'Nincs aktív riasztás';

  @override
  String homeWidgetAlertsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktív riasztás',
    );
    return '$_temp0';
  }

  @override
  String get homeWidgetAppsNone => 'Minden alkalmazás naprakész';

  @override
  String homeWidgetAppsUpdates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alkalmazáshoz van frissítés',
    );
    return '$_temp0';
  }

  @override
  String get homeWidgetIdle => 'Nem fut scrub vagy felhő szinkron';

  @override
  String homeWidgetMemoryText(String used, String total) {
    return '$used / $total';
  }

  @override
  String get settingsHomeWidgets => 'Kezdőképernyős widgetek';

  @override
  String get settingsHomeWidgetsHint =>
      'Widgetek frissítése a háttérben, nagyjából 15 percenként. Nyitott szervernél is frissülnek. A kezdőképernyőről adhatod hozzá őket; a telefon dönti el, mikor fut le valójában a frissítés.';

  @override
  String get settingsShortcuts => 'Siri és Parancsok';

  @override
  String get settingsShortcutsHint =>
      'A Siri és a Parancsok alkalmazás újraindíthat egy alkalmazást vagy futtathat egy felhő szinkront a szervereiden, anélkül hogy megnyitnád ezt az appot. A widgetekhez tárolt belépési adatokkal jelentkeznek be. A kétlépcsős azonosítású fiókok nem használhatók.';

  @override
  String get updateInstallLater => 'Telepítés, újraindítás később';

  @override
  String get updateInstallLaterBody =>
      'A szerver letölti és telepíti a frissítést, de tovább fut. A következő újraindításkor lép életbe.';

  @override
  String get updateStartedNoRestart =>
      'A frissítés elindult. A befejezéshez indítsd újra a szervert.';

  @override
  String get updateRestartNow => 'Újraindítás most';

  @override
  String get updateChangelog => 'Változások';

  @override
  String updateDownloadSize(String size) {
    return 'Letöltés mérete: $size';
  }

  @override
  String get settingsErrorLog => 'Hibanapló';

  @override
  String get logTitle => 'Hibanapló';

  @override
  String get logNote =>
      'A hibák és a sikertelen kapcsolódások itt, csak ezen a telefonon tárolódnak. A jelszavak és kulcsok kimaradnak, a szerverek címe viszont nem: megosztás előtt nézd át a naplót.';

  @override
  String get logEmptyTitle => 'Nincs bejegyzés';

  @override
  String get logEmptyBody => 'Az alkalmazás hibái itt jelennek meg.';

  @override
  String get logShare => 'Megosztás';

  @override
  String get logClear => 'Napló törlése';

  @override
  String get logClearBody =>
      'Ez minden bejegyzést töröl a telefonon lévő naplóból.';

  @override
  String get logClearConfirm => 'Törlés';

  @override
  String get logCopied => 'Napló kimásolva';

  @override
  String get logShareFailed => 'A napló megosztása nem sikerült';

  @override
  String get appLogsTitle => 'Naplók';

  @override
  String get appLogsPickContainer => 'Melyik napló látszódjon';

  @override
  String get appLogsNoContainers =>
      'Ennek az alkalmazásnak nincs konténere, aminek a naplóját meg lehetne mutatni.';

  @override
  String get appLogsEmpty => 'Még nincs kimenet.';

  @override
  String get appLogsNoMatches => 'Nincs találat.';

  @override
  String get appLogsFilter => 'Sorok szűrése';

  @override
  String get appLogsFollow => 'Ugrás a legutolsó sorra';

  @override
  String get appLogsClear => 'Törlés';

  @override
  String appLogsLastLines(int count) {
    return 'Utolsó $count sor';
  }

  @override
  String get diskSmartHealthy => 'Egészséges';

  @override
  String get diskSmartAttention => 'Figyelmet igényel';

  @override
  String get diskSmartFailing => 'Meghibásodik';

  @override
  String get diskSmartPowerOn => 'Üzemidő';

  @override
  String get diskSmartPowerOnAtTest => 'Üzemidő az utolsó teszten';

  @override
  String diskSmartHours(int hours) {
    return '$hours óra';
  }

  @override
  String get diskSmartReallocated => 'Átcsoportosított szektorok';

  @override
  String get diskSmartPending => 'Függőben lévő szektorok';

  @override
  String get diskSmartUncorrectable => 'Javíthatatlan szektorok';

  @override
  String diskSmartFailedWarning(String test) {
    return 'Az utolsó önteszt hibát talált: $test';
  }

  @override
  String diskSmartEarlierFailedWarning(String test) {
    return 'Egy korábbi önteszt hibát talált: $test';
  }

  @override
  String get overviewTitle => 'Áttekintés';

  @override
  String get overviewAllFine => 'Minden rendben';

  @override
  String overviewNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count szerver figyelmet igényel',
    );
    return '$_temp0';
  }

  @override
  String get overviewLevelOk => 'Rendben';

  @override
  String get overviewLevelAttention => 'Figyelem';

  @override
  String get overviewLevelProblem => 'Hiba';

  @override
  String get overviewLevelOffline => 'Nem elérhető';

  @override
  String overviewPoolsHealthy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tároló rendben',
    );
    return '$_temp0';
  }

  @override
  String overviewPoolsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tároló figyelmet igényel',
    );
    return '$_temp0';
  }

  @override
  String get overviewNoPools => 'Nincs tároló';

  @override
  String overviewAlerts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktív riasztás',
    );
    return '$_temp0';
  }

  @override
  String overviewAlertsCritical(int count) {
    return '$count kritikus';
  }

  @override
  String get overviewNoAlerts => 'Nincs aktív riasztás';

  @override
  String get overviewNoJobs => 'Nem fut semmi';

  @override
  String get overviewNeedsYou =>
      'Nyisd meg egyszer ezt a szervert, hogy elfogadd a tanúsítványát vagy megadd a 2FA-kódot.';

  @override
  String get overviewLoginRejected =>
      'A szerver elutasította a mentett bejelentkezést.';

  @override
  String get overviewUnreachable => 'A szerver nem érhető el.';

  @override
  String get appFormNotNumber => 'Adj meg egy számot';

  @override
  String get appFormTooSmall => 'Túl kicsi';

  @override
  String get appFormTooLarge => 'Túl nagy';

  @override
  String get appFormTooShort => 'Túl rövid';

  @override
  String get appFormTooLong => 'Túl hosszú';

  @override
  String get appFormInvalidChars => 'Meg nem engedett karaktereket tartalmaz';

  @override
  String get appFormNoSettings =>
      'Ennek az alkalmazásnak nincsenek beállításai.';

  @override
  String get appFormAdd => 'Elem hozzáadása';

  @override
  String get appFormLocked => 'Telepítés után nem módosítható';

  @override
  String get appFormJson => 'Szerkesztés JSON-ként';

  @override
  String get appFormFields => 'Vissza az űrlaphoz';

  @override
  String get appFormJsonLabel => 'Beállítások (JSON)';

  @override
  String get appFormJsonInvalid => 'Ez nem érvényes JSON.';

  @override
  String get appFormJsonObject =>
      'A beállításoknak JSON-objektumnak kell lenniük (kapcsos zárójelben a beállítások).';

  @override
  String get appInstallTitle => 'Alkalmazás telepítése';

  @override
  String get appInstallButton => 'Telepítés';

  @override
  String get appInstallName => 'Alkalmazás neve';

  @override
  String get appInstallNameHelp =>
      'Kisbetűk, számjegyek és kötőjelek, betűvel kezdődően';

  @override
  String get appInstallNameInvalid =>
      'Kisbetűket, számjegyeket és kötőjeleket használj (legfeljebb 40), betűvel kezdve';

  @override
  String get appInstallVersion => 'Telepítendő verzió';

  @override
  String get appInstallTrain => 'Csatorna';

  @override
  String appInstalled(String name) {
    return 'A(z) $name telepítve';
  }

  @override
  String appInstalling(String name) {
    return 'A(z) $name telepítése folyamatban. A szerver beállítása közben megjelenik a listában.';
  }

  @override
  String get catalogTitle => 'Alkalmazáskatalógus';

  @override
  String get catalogRefresh => 'Katalógus frissítése';

  @override
  String get catalogRefreshed => 'Katalógus frissítve';

  @override
  String get catalogSearch => 'Alkalmazások keresése';

  @override
  String get catalogAll => 'Mind';

  @override
  String get catalogCustomAppSection => 'Saját';

  @override
  String get catalogCustomApp => 'Egyéni alkalmazás';

  @override
  String get catalogCustomAppHint =>
      'Bármilyen konténer telepítése Docker Compose fájlból';

  @override
  String catalogAppsSection(int count) {
    return 'Alkalmazások ($count)';
  }

  @override
  String get catalogEmpty => 'Nincs találat.';

  @override
  String get catalogInstalled => 'Telepítve';

  @override
  String get catalogInstalledNote =>
      'Ebből már van telepített alkalmazás. Adj az újnak másik nevet.';

  @override
  String get dockerUnconfigured =>
      'Az alkalmazásokhoz előbb egy tároló (pool) kell. Válassz egyet a TrueNAS webes felületén az Alkalmazások > Beállítások > Pool kiválasztása alatt, aztán gyere vissza.';

  @override
  String get dockerNotRunning =>
      'Az alkalmazások most nem futnak a szerveren, ezért nem telepíthető semmi.';

  @override
  String get appCustomCompose => 'Docker Compose fájl';

  @override
  String get appCustomComposeHelp => 'Illeszd be egy compose.yaml tartalmát';

  @override
  String get appCustomComposeJson => 'Docker Compose beállítás (JSON)';

  @override
  String get appEditConfig => 'Beállítások szerkesztése';

  @override
  String appEditTitle(String name) {
    return '$name szerkesztése';
  }

  @override
  String get appEditRestartNote =>
      'A mentés alkalmazza a módosításokat, és újratelepíti az alkalmazást.';

  @override
  String get appEditNoFormNote =>
      'A katalógus nem adja meg ennek a verziónak az űrlapját, ezért a beállítások JSON-ként látszanak. A mentés újratelepíti az alkalmazást.';

  @override
  String get appEditCustomNote =>
      'Az egyéni alkalmazás a Docker Compose beállításaival adható meg. A mentés újratelepíti az alkalmazást.';

  @override
  String appConfigSaved(String name) {
    return 'A(z) $name frissítve';
  }

  @override
  String appConfigApplying(String name) {
    return 'A módosítások alkalmazása a(z) $name alkalmazáson. A szerver újratelepíti.';
  }

  @override
  String get shortcutAdd => 'Hozzáadás a kezdőképernyőhöz';

  @override
  String shortcutPickTitle(String name) {
    return '$name parancsikon';
  }

  @override
  String shortcutLabelStart(String name) {
    return '$name indítása';
  }

  @override
  String shortcutLabelStop(String name) {
    return '$name leállítása';
  }

  @override
  String shortcutLabelRestart(String name) {
    return '$name újraindítása';
  }

  @override
  String shortcutLabelSync(String name) {
    return '$name szinkronizálása';
  }

  @override
  String get shortcutUnsupported =>
      'Ez az indítóképernyő nem tud parancsikonokat hozzáadni.';

  @override
  String get shortcutTaskMissing =>
      'Ez a szinkronizálási feladat már nem létezik.';

  @override
  String get shortcutConfirmBody => 'Ezt egy kezdőképernyős parancsikon kérte.';

  @override
  String get vmCreateTitle => 'Új virtuális gép';

  @override
  String vmEditTitle(String name) {
    return '$name szerkesztése';
  }

  @override
  String vmCreated(String name) {
    return '$name létrehozva';
  }

  @override
  String vmSaved(String name) {
    return '$name mentve';
  }

  @override
  String get vmEditNote =>
      'A futó gépen végzett módosítások a következő indításkor lépnek életbe.';

  @override
  String get vmSectionGeneral => 'Általános';

  @override
  String get vmName => 'Név';

  @override
  String get vmDescription => 'Leírás';

  @override
  String get vmSectionProcessor => 'Processzor és memória';

  @override
  String get vmVcpusField => 'Virtuális CPU-k (foglalatok)';

  @override
  String vmVcpusMax(int count) {
    return 'A gazda legfeljebb $count szálat enged összesen';
  }

  @override
  String get vmCoresField => 'Mag CPU-nként';

  @override
  String get vmThreadsField => 'Szál magonként';

  @override
  String get vmCpuMode => 'CPU mód';

  @override
  String get vmCpuModeCustom => 'Egyéni';

  @override
  String get vmCpuModeHostModel => 'Gazda modellje';

  @override
  String get vmCpuModeHostPassthrough => 'Gazda átengedése';

  @override
  String get vmCpuModel => 'CPU modell';

  @override
  String get vmCpuModelDefault => 'Alapértelmezett';

  @override
  String get vmMemoryField => 'Memória (MiB)';

  @override
  String get vmMinMemoryField => 'Minimális memória (MiB)';

  @override
  String get vmMinMemoryHelp =>
      'Hagyd üresen, ha a gép fix mennyiséget kapjon.';

  @override
  String get vmSectionBoot => 'Indítás és óra';

  @override
  String get vmBootloader => 'Indítási mód';

  @override
  String get vmClock => 'Vendég órája';

  @override
  String get vmClockLocal => 'Helyi idő';

  @override
  String get vmShutdownTimeout => 'Leállítási időkorlát';

  @override
  String get vmShutdownTimeoutHelp =>
      'Ennyi másodpercet kap a vendég a leállásra, mielőtt kikapcsolják.';

  @override
  String vmSeconds(int count) {
    return '$count mp';
  }

  @override
  String get vmAutostartField => 'Indítás a szerver indulásakor';

  @override
  String get vmSectionAdvanced => 'Haladó';

  @override
  String get vmVideoModel => 'Videokártya';

  @override
  String get vmEnsureDisplay => 'Kijelző eszköz hozzáadása';

  @override
  String get vmEnsureDisplayHelp =>
      'Ha a gépnek nincs, hozzáad egyet, hogy lásd a képernyőjét.';

  @override
  String get vmHyperv => 'Hyper-V könnyítések';

  @override
  String get vmHypervHelp => 'Gyorsabbá teszi a Windows vendégeket.';

  @override
  String get vmHideFromMsr => 'Hipervizor elrejtése a vendég elől';

  @override
  String get vmHideFromMsrHelp => 'Egyes programok nem futnak virtuális gépen.';

  @override
  String get vmTpm => 'Virtuális TPM';

  @override
  String get vmSectionNewDevices => 'Eszközök';

  @override
  String get vmNewDisk => 'Lemez létrehozása';

  @override
  String get vmNewNic => 'Hálózati kártya hozzáadása';

  @override
  String get vmInstallImage => 'Telepítő lemezkép (ISO útvonala)';

  @override
  String get vmInstallImageHelp =>
      'Elhagyható. Egy fájl a szerveren, pl. /mnt/tank/iso/win11.iso';

  @override
  String get vmSectionSettings => 'Beállítások';

  @override
  String get vmInfoCpu => 'Processzor';

  @override
  String vmInfoCpuValue(int total, String layout) {
    return '$total vCPU ($layout)';
  }

  @override
  String get vmInfoMemory => 'Memória';

  @override
  String get vmDevices => 'Eszközök';

  @override
  String get vmDevicesEmpty => 'Nincs eszköz';

  @override
  String get vmDeviceAdd => 'Eszköz hozzáadása';

  @override
  String vmDeviceAddTitle(String type) {
    return '$type hozzáadása';
  }

  @override
  String vmDeviceEditTitle(String type) {
    return '$type szerkesztése';
  }

  @override
  String get vmDeviceSaved => 'Eszköz mentve';

  @override
  String get vmDeviceRemove => 'Eltávolítás';

  @override
  String get vmDeviceRemoved => 'Eszköz eltávolítva';

  @override
  String vmDeviceRemoveTitle(String type) {
    return 'Eltávolítod ezt: $type?';
  }

  @override
  String get vmDeviceRemoveBody =>
      'Az eszköz kikerül a gépből. A következő indításkor lép életbe.';

  @override
  String get vmDeviceDestroyZvol =>
      'A zvol megsemmisítése is (az adatai törlődnek)';

  @override
  String get vmDeviceNote =>
      'A módosítások a gép következő indításakor lépnek életbe.';

  @override
  String get vmDeviceDisk => 'Lemez (zvol)';

  @override
  String get vmDeviceRaw => 'Nyers fájl';

  @override
  String get vmDeviceCdrom => 'CD-ROM (ISO)';

  @override
  String get vmDeviceNic => 'Hálózati kártya';

  @override
  String get vmDeviceDisplay => 'Kijelző';

  @override
  String get vmDevicePci => 'PCI eszköz';

  @override
  String get vmDeviceUsb => 'USB eszköz';

  @override
  String get vmDeviceBus => 'Busz';

  @override
  String get vmDeviceBusHelp =>
      'A VirtIO gyorsabb; az AHCI minden operációs rendszerrel működik.';

  @override
  String get vmDeviceNewZvol => 'Új zvol';

  @override
  String get vmDeviceExistingZvol => 'Meglévő zvol';

  @override
  String get vmDevicePool => 'Tároló';

  @override
  String get vmDeviceZvolName => 'Zvol neve';

  @override
  String get vmDeviceZvolNameHelp => 'Elhagyható. Üresen a gép nevéből képzi.';

  @override
  String get vmDeviceSizeGib => 'Méret (GiB)';

  @override
  String get vmDeviceZvol => 'Zvol';

  @override
  String get vmDevicePath => 'Útvonal';

  @override
  String get vmDeviceZvolPathHelp => 'pl. /dev/zvol/tank/vm-disk';

  @override
  String get vmDeviceRawPathHelp =>
      'Egy fájl a szerveren, pl. /mnt/tank/vm/disk.img';

  @override
  String get vmDeviceCdromPathHelp =>
      'Egy ISO fájl a szerveren, pl. /mnt/tank/iso/win11.iso';

  @override
  String get vmNicType => 'Kártya típusa';

  @override
  String get vmNicTypeHelp =>
      'A VirtIO gyorsabb; az E1000 külön illesztőprogram nélkül is működik.';

  @override
  String get vmNicAttach => 'Csatlakoztatás ide';

  @override
  String get vmMac => 'MAC-cím';

  @override
  String get vmMacHelp => 'Hagyd üresen véletlen címhez.';

  @override
  String get vmMacRandom => 'Véletlen cím';

  @override
  String get vmTrustRx => 'Vendég fogadási szűrőinek elfogadása';

  @override
  String get vmTrustRxHelp =>
      'Engedi, hogy a vendég módosítsa a MAC-címét és a fogadási módokat.';

  @override
  String get vmResolution => 'Felbontás';

  @override
  String get vmBind => 'Figyelés ezen';

  @override
  String get vmDisplayPassword => 'Jelszó';

  @override
  String get vmDisplayWeb => 'Webes elérés';

  @override
  String get vmDisplayWebHelp => 'Böngészőből is megnyitható a kijelző.';

  @override
  String get vmPciDevice => 'PCI eszköz';

  @override
  String get vmPciDeviceHelp => 'Az eszköz címe, pl. pci_0000_01_00_0';

  @override
  String get vmUsbController => 'USB vezérlő';

  @override
  String get vmUsbDevice => 'USB eszköz';

  @override
  String get vmDeviceJson => 'Tulajdonságok (JSON)';

  @override
  String get vmDeviceJsonInvalid => 'Ez nem érvényes JSON.';

  @override
  String vmDeleteTitle(String name) {
    return 'Törlöd: $name?';
  }

  @override
  String get vmDeleteBody =>
      'A gép és az eszközlistája törlődik. A lemezei megmaradnak, hacsak nem kéred a megsemmisítésüket.';

  @override
  String get vmDeleteDisks =>
      'A lemezei megsemmisítése is (az adatok törlődnek)';

  @override
  String get jobsActive => 'Folyamatban';

  @override
  String get jobsFinished => 'Befejezett';

  @override
  String storageDiskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lemez',
      one: '1 lemez',
    );
    return '$_temp0';
  }

  @override
  String storageHottest(String temp) {
    return 'legmelegebb $temp °C';
  }

  @override
  String storageTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count feladat',
      one: '1 feladat',
    );
    return '$_temp0';
  }

  @override
  String storageTasksFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count feladat sikertelen',
      one: '1 feladat sikertelen',
    );
    return '$_temp0';
  }

  @override
  String dashboardUptime(String time) {
    return '$time óta fut';
  }

  @override
  String get commonYes => 'Igen';

  @override
  String get commonNo => 'Nem';

  @override
  String get s3Title => 'Objektumtár (S3)';

  @override
  String s3BucketCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vödör',
      one: '1 vödör',
      zero: 'Nincs vödör',
    );
    return '$_temp0';
  }

  @override
  String get s3Buckets => 'Vödrök';

  @override
  String get s3NoBuckets => 'Még nincs vödör';

  @override
  String get s3AddBucket => 'Vödör hozzáadása';

  @override
  String get s3BucketName => 'Vödör neve';

  @override
  String get s3BucketNameRule =>
      '3–63 kisbetű, számjegy, pont vagy kötőjel; betűvel vagy számmal kezdődjön és végződjön';

  @override
  String get s3Owner => 'Tulajdonos';

  @override
  String s3OwnedBy(String name) {
    return 'Tulajdonos: $name';
  }

  @override
  String get s3NoUsers =>
      'Előbb hozzon létre egy felhasználói fiókot. A root fiók nem lehet tulajdonos.';

  @override
  String get s3Existing => 'Meglévő adatkészlet megosztása';

  @override
  String get s3ExistingHint => 'S3-on csak olvasható';

  @override
  String get s3Dataset => 'Adatkészlet';

  @override
  String get s3ParentDataset => 'Létrehozás itt';

  @override
  String s3NewDataset(String dataset) {
    return 'Új adatkészlet: $dataset';
  }

  @override
  String get s3Versioning => 'Verziózás';

  @override
  String get s3VersioningHint =>
      'Megőrzi a régi verziókat. Bekapcsolás után csak szüneteltethető.';

  @override
  String get s3VersioningOn => 'Verziózás bekapcsolva';

  @override
  String get s3VersioningUnlicensed => 'A verziózáshoz licenc szükséges.';

  @override
  String get s3BucketCreated => 'Vödör hozzáadva';

  @override
  String get s3BucketSaved => 'Vödör mentve';

  @override
  String get s3BucketDeleted => 'Vödör eltávolítva';

  @override
  String s3BucketDeleteTitle(String name) {
    return 'Törli a(z) $name vödröt?';
  }

  @override
  String s3BucketDeleteBody(String dataset) {
    return 'Az S3 többé nem szolgálja ki. A(z) $dataset adatkészlet és objektumai a tárolókészleten maradnak.';
  }

  @override
  String get s3ListensDefault => 'Minden címen, a 9000-es porton figyel (HTTP)';

  @override
  String s3Listens(String addresses) {
    return 'Figyelt címek: $addresses';
  }

  @override
  String get s3Keys => 'Hozzáférési kulcsok';

  @override
  String get s3NoKeys => 'Még nincs hozzáférési kulcs';

  @override
  String get s3AddKey => 'Hozzáférési kulcs hozzáadása';

  @override
  String get s3KeyCreatedTitle => 'Hozzáférési kulcs létrehozva';

  @override
  String get s3KeyCreatedBody =>
      'Másolja ki most a titkos kulcsot. Később nem jelenik meg újra.';

  @override
  String get s3AccessKeyId => 'Hozzáférési kulcs azonosítója';

  @override
  String get s3SecretKey => 'Titkos hozzáférési kulcs';

  @override
  String s3Copied(String label) {
    return 'Vágólapra másolva: $label';
  }

  @override
  String get s3KeyDisable => 'Letiltás';

  @override
  String get s3KeyEnable => 'Engedélyezés';

  @override
  String get s3KeyDisabled => 'Hozzáférési kulcs letiltva';

  @override
  String get s3KeyEnabled => 'Hozzáférési kulcs engedélyezve';

  @override
  String get s3KeyDeleted => 'Hozzáférési kulcs törölve';

  @override
  String s3KeyDeleteTitle(String name) {
    return 'Törli a(z) $name hozzáférési kulcsot?';
  }

  @override
  String get s3KeyDeleteBody =>
      'Az ezt használó kliensek többé nem tudnak bejelentkezni.';

  @override
  String get s3KeyExpired => 'Lejárt';

  @override
  String get s3KeyUserMissing => 'A fiók hiányzik';

  @override
  String get s3KeySecretLost => 'A titkos kulcs elveszett, hozzon létre újat';

  @override
  String get s3ServiceStopped =>
      'Az S3 szolgáltatás le van állítva, ezért a kliensek nem érik el a vödröket.';

  @override
  String get webshareTitle => 'WebShare';

  @override
  String get webshareHomeBase => 'Saját mappák';

  @override
  String get webshareHomeBaseHint =>
      'Itt jön létre minden felhasználó saját mappája. Ez csak egy megosztásnál lehet bekapcsolva.';

  @override
  String get webshareUnlicensed => 'A WebShare-hez licenc szükséges';

  @override
  String get webshareAccessHint =>
      'A bejelentkezéshez a fióknak WebShare-hozzáférés kell. Ezt a fiókon kapcsolhatja be a Felhasználók között.';

  @override
  String get nvmetAddSubsystem => 'Alrendszer hozzáadása';

  @override
  String get nvmetName => 'Név';

  @override
  String get nvmetRename => 'Átnevezés';

  @override
  String get nvmetDeleteSubsystem => 'Alrendszer törlése';

  @override
  String nvmetDeleteTitle(String name) {
    return '$name törlése?';
  }

  @override
  String get nvmetDeleteBody =>
      'A csatlakozó gépek elveszítik a lemezeit. A zvolok és fájlok megmaradnak.';

  @override
  String get nvmetDeleted => 'Alrendszer törölve';

  @override
  String get nvmetNqn => 'NQN';

  @override
  String get nvmetStorage => 'Megosztott tárhely';

  @override
  String get nvmetAddStorage => 'Zvol vagy fájl hozzáadása';

  @override
  String get nvmetNoStorage =>
      'Még nincs semmi megosztva. Adj hozzá egy zvolt vagy fájlt.';

  @override
  String get nvmetZvol => 'Zvol';

  @override
  String get nvmetFile => 'Fájl';

  @override
  String get nvmetFileName => 'Fájlnév';

  @override
  String get nvmetFileNameInvalid => 'Adj meg egy fájlnevet / jel nélkül';

  @override
  String get nvmetFileSize => 'Méret (GiB)';

  @override
  String get nvmetFileSizeHelp =>
      'Hagyd üresen, ha már meglévő fájlt osztasz meg.';

  @override
  String get nvmetNoZvols =>
      'Nincs szabad zvol. Hozz létre egyet a Tárhely alatt, vagy ossz meg egy fájlt.';

  @override
  String get nvmetRemove => 'Eltávolítás';

  @override
  String nvmetRemoveTitle(String name) {
    return '$name eltávolítása?';
  }

  @override
  String get nvmetRemoveStorageBody =>
      'A csatlakozó gépek elveszítik ezt a lemezt. A zvol vagy fájl megmarad.';

  @override
  String get nvmetPorts => 'Portok';

  @override
  String get nvmetAddPort => 'Port hozzáadása';

  @override
  String get nvmetNewPort => 'Új port…';

  @override
  String get nvmetNoPorts =>
      'A hálózatról még nem érhető el. Adj hozzá egy portot.';

  @override
  String get nvmetPortAddress => 'IP-cím';

  @override
  String get nvmetPortAddressHelp =>
      'A szerver címe. Csak a fix címek jelennek meg.';

  @override
  String get nvmetPortNumber => 'Portszám';

  @override
  String nvmetPortCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count port',
      zero: 'Nincs port',
    );
    return '$_temp0';
  }

  @override
  String get nvmetRemovePortBody =>
      'A gépek ezen a címen többé nem érik el az alrendszert. Maga a port megmarad.';

  @override
  String get nvmetAccess => 'Ki csatlakozhat';

  @override
  String get nvmetAllowAny => 'Bármely gép engedélyezése';

  @override
  String get nvmetAllowAnyTitle =>
      'Engedélyezed, hogy bármely gép csatlakozzon?';

  @override
  String get nvmetAllowAnyBody =>
      'Minden gép, amely eléri ezt a szervert, csatlakozhat, és olvashatja és írhatja a megosztott lemezeket.';

  @override
  String get nvmetAddHost => 'Gép hozzáadása';

  @override
  String get nvmetNewHost => 'Új gép…';

  @override
  String get nvmetHostNqn => 'A gép NQN-je';

  @override
  String get nvmetHostNqnHelp => 'A másik gépen: /etc/nvme/hostnqn';

  @override
  String get nvmetNoHosts =>
      'Egy gép sincs engedélyezve, így semmi sem tud csatlakozni. Adj hozzá egyet, vagy engedélyezz bármely gépet.';

  @override
  String get nvmetRemoveHostBody =>
      'Ez a gép többé nem csatlakozhat ehhez az alrendszerhez.';

  @override
  String get updateProfileTitle => 'Frissítési profil';

  @override
  String updateProfileValue(String profile) {
    return 'Frissítési profil: $profile';
  }

  @override
  String get updateProfileNote =>
      'Csak az ehhez minősített kiadásokat ajánlja fel.';

  @override
  String get updateProfileChanged => 'Frissítési profil módosítva';

  @override
  String get userOneTimePassword => 'Egyszer használatos jelszó';

  @override
  String userOneTimeTitle(String name) {
    return 'Egyszer használatos jelszó: $name';
  }

  @override
  String get userOneTimeBody =>
      'Egyszer lehet vele bejelentkezni, 24 órán belül. Másold ki most, mert többé nem jelenik meg.';

  @override
  String get sharePurpose => 'Cél';

  @override
  String get sharePurposeDefault => 'Általános megosztás';

  @override
  String get sharePurposeDefaultHelp =>
      'A legtöbb számítógéppel és telefonnal működik.';

  @override
  String get sharePurposeTimeMachine => 'Time Machine';

  @override
  String get sharePurposeTimeMachineHelp =>
      'A Macek ide készíthetnek biztonsági mentést.';

  @override
  String get sharePurposeMultiprotocol => 'Többprotokollos';

  @override
  String get sharePurposeMultiprotocolHelp =>
      'Olyan mappához, amelyet NFS, FTP vagy alkalmazás is használ. SMB-n lassabb.';

  @override
  String get sharePurposePrivate => 'Privát adatkészletek';

  @override
  String get sharePurposePrivateHelp =>
      'Minden felhasználó saját adatkészletet kap.';

  @override
  String get sharePurposeTimeLocked => 'Időzáras';

  @override
  String get sharePurposeTimeLockedHelp =>
      'A fájlok 15 perc türelmi idő után SMB-n csak olvashatók.';

  @override
  String get sharePurposeFcp => 'Final Cut Pro';

  @override
  String get sharePurposeFcpHelp =>
      'Az Apple Final Cut Próhoz ajánlott beállításaival.';

  @override
  String get sharePurposeVeeam => 'Veeam tároló';

  @override
  String get sharePurposeVeeamHelp =>
      'Veeam mentésekhez. TrueNAS Enterprise licencet igényel.';

  @override
  String get vmSecureBoot => 'Secure Boot';

  @override
  String get vmSecureBootHelp =>
      'Csak aláírt rendszert indít el. A Windows 11-nek ez és TPM kell.';

  @override
  String get vmSecureBootFixed => 'A gép létrehozásakor lett beállítva.';

  @override
  String get ctCreateTitle => 'Új konténer';

  @override
  String get ctImage => 'Lemezkép';

  @override
  String get ctImageChoose => 'Lemezkép választása';

  @override
  String get ctImageSearch => 'Lemezképek keresése';

  @override
  String get ctImageEmpty => 'Nincs ilyen lemezkép';

  @override
  String get ctImageVersion => 'Verzió';

  @override
  String get ctNoPool =>
      'Egyik tárolóra sem tehető konténer. Előbb hozz létre vagy oldj fel egy tárolót.';

  @override
  String get ctNameHelp => 'Betűk, számok, kötőjelek és pontok.';

  @override
  String get ctNameStopFirst => 'Átnevezéshez állítsd le a konténert.';

  @override
  String get ctSectionResources => 'Erőforrások';

  @override
  String get ctMemory => 'Memóriakorlát (MiB)';

  @override
  String get ctMemoryHelp => 'Hagyd üresen, ha nem kell korlát.';

  @override
  String get ctMemoryNone => 'Nincs korlát';

  @override
  String get ctCpuset => 'Processzormagok';

  @override
  String get ctCpusetHelp => 'Például 0-3 vagy 0,2. Hagyd üresen az összeshez.';

  @override
  String get ctCpusetInvalid =>
      'Számokat és tartományokat adj meg, például 0-3,6';

  @override
  String get ctCpusetAll => 'Mind';

  @override
  String get ctSectionStartup => 'Indítás és óra';

  @override
  String get ctClock => 'Konténer órája';

  @override
  String get ctShutdownHelp =>
      'Ennyi másodpercet kap a leállásra, mielőtt kilövik (5–300).';

  @override
  String get ctSectionNetwork => 'Hálózat';

  @override
  String get ctNicHelp => 'Enélkül a konténernek nincs hálózata.';

  @override
  String get ctNicDefaultBridge => 'Alapértelmezett híd';

  @override
  String get ctNicDefaultRoute =>
      'Alapértelmezett útvonal interfésze (macvlan)';

  @override
  String ctCreating(String name) {
    return '$name létrehozása';
  }

  @override
  String get ctCreatingNote =>
      'A letöltés akkor is folytatódik, ha elhagyod ezt a képernyőt. Maradj csatlakozva a szerverhez, hogy a hálózati kártya is bekerüljön.';

  @override
  String get ctCreatingNoteNoNic =>
      'A szerver akkor is folytatja, ha elhagyod ezt a képernyőt.';

  @override
  String ctCreatedNoNic(String name, String error) {
    return '$name létrejött, de a hálózati kártyát nem sikerült hozzáadni: $error';
  }

  @override
  String get ctEditNote =>
      'A módosítások a konténer következő indításakor lépnek életbe.';

  @override
  String get ctIdmap => 'Felhasználói azonosítók';

  @override
  String get ctIdmapDefault => 'Nem kiváltságos';

  @override
  String get ctIdmapIsolated => 'Nem kiváltságos, elszigetelt';

  @override
  String get ctIdmapNone => 'Kiváltságos';

  @override
  String get ctNoNetwork =>
      'Nincs hálózati kártya, ezért a konténernek nincs hálózata.';

  @override
  String get ctDeleteBody => 'A konténer és a fájljai véglegesen törlődnek.';

  @override
  String get ctDeleteRunningBody =>
      'A konténer előbb leáll, majd a fájljaival együtt véglegesen törlődik.';

  @override
  String get ctDeleteRecursive =>
      'A pillanatképeit és alárendelt adatkészleteit is törli';

  @override
  String get ctDeleteRecursiveHelp =>
      'Akkor kell, ha van ilyen. Nem állíthatók helyre.';

  @override
  String get ctDeviceFilesystem => 'Megosztott mappa';

  @override
  String get ctDeviceGpu => 'GPU';

  @override
  String get ctFsSource => 'Mappa a szerveren';

  @override
  String get ctFsSourceHelp => 'Például /mnt/tank/media';

  @override
  String get ctFsSourceInvalid => 'A /mnt/ előtaggal kell kezdődnie';

  @override
  String get ctFsTarget => 'Útvonal a konténerben';

  @override
  String get ctFsTargetHelp => 'Például /media';

  @override
  String get ctFsTargetInvalid => 'A / jellel kell kezdődnie';

  @override
  String get ctNoGpu => 'Ezen a szerveren nincs konténernek adható GPU.';

  @override
  String get ctNoUsb => 'Ezen a szerveren nincs szabad USB-eszköz.';

  @override
  String get ctDeviceRemoveBody =>
      'A konténer a továbbiakban nem kapja meg ezt az eszközt.';

  @override
  String get ctDeviceStopFirst =>
      'Eszköz eltávolításához állítsd le a konténert.';
}
