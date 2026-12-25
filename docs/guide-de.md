# Boreal verwenden

[English](guide.md) | **Deutsch** | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## Überwachung starten

1. Lade die DMG-Datei und die SHA-256-Datei der [aktuellen Version](https://github.com/NeverStock/Boreal/releases/latest) herunter. [Prüfe das Image](../SECURITY.md) vor dem Öffnen. Diese Testversion hat keine Developer-ID-Signatur oder Apple-Notarisierung. Lass Gatekeeper aktiviert. Brich bei unklarer Herkunft, abweichender Prüfsumme oder einer Warnung vor Schadsoftware oder beschädigten Dateien ab.

   Speichere für Boreal 2.30 beide Dateien im Ordner „Downloads“. Führe diesen Befehl im Terminal aus und achte auf die Meldung `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. Öffne unter macOS 13 oder neuer das Image und doppelklicke auf **Boreal Installer**. Der Installer übernimmt die Systemsprache. Über den Globus kannst du sie ändern. Wähle **Überwachung** → **Boreal installieren** → **Boreal öffnen**. Boreal wird ohne Adminrechte in `~/Applications` installiert. macOS steuert die Lüfter. Beende den Installer und wirf das Image aus.

Klicke auf das Symbol in der Menüleiste. Die Grafik zeigt die CPU- und GPU-Temperaturen der letzten Minute. Auf unterstützten Macs mit Apple-Chip schätzt **SoC-Leistung** die aktuelle Leistungsaufnahme des Chips in Watt. Gesamtverbrauch und Akkuentladung werden dabei nicht gemessen.

**0 U/min** bedeutet Stillstand, ein Strich einen fehlenden Messwert. Bei lüfterlosen Macs entfällt dieser Bereich. Siehe [verfügbare Sensoren](../COMPATIBILITY.md#reading-the-display).

## Menüleiste anpassen

Öffne **Einstellungen** über das Zahnrad oder mit **⌘,**. Wähle unter **Sprache** die Option **System** oder eine Sprache. Unter **Menüleiste** gibt es drei Ansichten.

- **Symbol und Werte** — Symbol und aktuelle Werte anzeigen. Die Chip-Leistung lässt sich separat ausblenden.
- **Nur Symbol** — Nur das Symbol anzeigen.
- **Ausblenden** — Den Eintrag ausblenden. Öffne Boreal erneut im Ordner „Programme“, um das Fenster anzuzeigen.

Das Symbol folgt dem schnellsten Lüfter, auch bei Steuerung durch macOS. Ohne positive Drehzahl steht es still. Bei ausgeblendetem Symbol, im Displayruhezustand oder bei reduzierter Bewegung pausiert die Animation. Eine Warnung hat Vorrang, falls die Rückgabe an macOS unbestätigt bleibt.

Beim Schließen des letzten Fensters endet der Fensterprozess. Die Überwachung läuft weiter. Mit **⌘Q** beendest du Boreal.

## Drosselt mein Mac die Leistung?

Klicke unter der Grafik auf **Drosselung**. Die Details zeigen den thermischen Zustand von macOS sowie verfügbare Grenzen für CPU-Geschwindigkeit, CPU-Zeit und thermisch bedingte GPU-Leistung.

| Status | Bedeutung |
| --- | --- |
| **Nicht erkannt** | Derzeit keine Anzeichen. Kurze Einbrüche oder einzelne betroffene Kerne können unbemerkt bleiben. |
| **Messung…** | Boreal ermittelt einen Vergleichswert. |
| **Aktiv** | macOS meldet eine hohe oder kritische thermische Belastung mit Leistungseinbußen. |
| **Aktiv (GPU)** | Die Temperaturregelung der GPU meldet eine Leistungsgrenze. |
| **Leistungsabfall** | Dieselbe stark ausgelastete Kerngruppe wechselt wiederholt auf niedrigere Leistungsstufen. |
| **Wahrscheinlich (CPU)** | Der Einbruch fällt mit erhöhter thermischer Belastung zusammen oder hält bei hoher CPU-Temperatur an. Dies ist eine Schätzung. |
| **CPU-Limit bestätigt** | macOS begrenzt CPU-Geschwindigkeit oder CPU-Zeit auf unter 100 %. Auch die Energieverwaltung kann das verursachen. |
| **Keine Daten** | Kein Messwert verfügbar. |

Auf `Mac17,9` ist **CPU unter Last** experimentell. Die Prüfung läuft unter Last etwa alle 4 Sekunden, bei Hitze alle 2 Sekunden und pausiert bei geringer Last. Grün bedeutet keine Anzeichen, Gelb eine Verlangsamung, Orange eine wahrscheinliche Drosselung und Rot eine bestätigte Grenze. Systembelastung durch Wärme und GPU-Grenzen haben Vorrang. **CPU-Limitsignal** allein belegt keinen Leistungseinbruch.

Bei verifiziertem Lüfterprofil kann ein kühler Mac alle 2 Sekunden zwei Messpunkte zusammen anzeigen. Regelung und Diagnose laufen bei jeder Messung. Lastanstieg, Warnungen und Moduswechsel erscheinen sofort. Reine Überwachung behält den normalen Takt.

Die zusätzliche CPU-Prüfung läuft nur bei sichtbarem Fenster. Temperatur allein löst die Anzeige nicht aus. Mehr zu den [Signalen](../COMPATIBILITY.md#throttling-signals).

## Experimentelle Lüftersteuerung

**Überwachung und Lüftersteuerung** ist nur auf einem MacBook Pro mit M5 Pro und der Kennung `Mac17,9` im nativen arm64-Modus verfügbar. Die separate Installation erfordert Adminrechte. Lies zuerst die [Anleitung zur Einrichtung und Wiederherstellung](../CONTROL.md). Für den Alltag und Kompatibilitätsberichte genügt **Überwachung**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/de-dark.png">
    <img src="../images/guides/de-light.png" width="480" alt="Simulierte Lüftersteuerung mit 85 °C Schwelle, frühem Start und Rückgabe an macOS bei 77 °C">
  </picture>
</p>

Aktiviere **Automatische Kühlung** und wähle unter **Startschwelle** 75, 80 oder 85 °C. Bei automatischer Rückgabe übernimmt macOS, sobald die Temperatur 10 Sekunden lang auf oder unter dem Rückgabewert liegt. Steigt die Last erneut, können bis zu 3 Sekunden hinzukommen. Ohne automatische Rückgabe behält Boreal auch nach dem Abkühlen die Kontrolle. Schalte für die manuelle Übergabe **Automatische Kühlung** aus und prüfe, ob macOS übernommen hat.

Der Schalter **Zurück zu macOS** aktiviert oder deaktiviert die automatische Rückgabe. Klicke auf die Temperatur und gib eine ganze Zahl ein. **Return** oder ein Fokuswechsel speichert, **Esc** verwirft die Eingabe. Ungültige Werte setzen den alten Wert wieder ein. Bei 85 °C sind 55–84 °C in Schritten von 1 °C möglich. Beim Ändern der Hauptschwelle bleibt der Abstand erhalten.

Die [Lüfterkurve](../images/guides/de-curve.png) nutzt die höhere CPU- oder GPU-Temperatur. Bei 85 °C Schwelle und 77 °C Rückgabe kann **Frühzeitig** ab 78 °C kühlen, wenn der Chip 3 Sekunden lang mindestens 35 W aufnimmt.

Die Kurve regelt die Lüfter. Die werkseitigen Temperaturgrenzen bleiben gleich. Spitzenwerte hängen von Last und Kühlleistung ab. Vergleiche Temperatur, Leistung und Drehzahl im [dreiminütigen M5-Pro-Test](benchmark.md).

## Nach Updates suchen

Ab 2.30 sucht Boreal im Betrieb täglich auf GitHub nach stabilen Versionen. Deaktiviere bei Bedarf **Täglich nach Updates suchen** in den Einstellungen. **Nach Updates suchen…** ist dort und per Rechtsklick auf das Menüleistensymbol verfügbar. Bis einschließlich 2.29 musst du den [Installer einmal manuell laden](https://github.com/NeverStock/Boreal/releases/latest).

1. Prüfe Versionen, Dateigröße und Hinweise in der Sprache der GitHub-Veröffentlichung. Wähle **Später** zum Verschieben oder **Auf GitHub ansehen** für Details.
2. Klicke auf **Laden**. Boreal vergleicht DMG-Größe und SHA-256 mit GitHub. Das prüft die Integrität, kann aber den Herausgeber nicht bestätigen. Lies die [Sicherheitshinweise](../SECURITY.md#release-checks).
3. Wenn du der Version vertraust, wähle **Installer öffnen**. Boreal prüft das Image erneut und bittet macOS um den Start. Lass Gatekeeper aktiv. Brich bei Schadsoftware- oder Beschädigungswarnungen ab.
4. Folge bei Lüftersteuerung zuerst den [Schritten für geschützte Installationen](../CONTROL.md#set-up-from-the-disk-image) und prüfe, ob macOS die Lüfter steuert. Beende Boreal mit **⌘Q** und wähle **Boreal aktualisieren**. Geschützte Dateien erfordern eine Adminfreigabe. Öffne Boreal wieder, beende den Installer und wirf das Image aus.

## Boreal aktualisieren oder entfernen

Bewahre ein vertrauenswürdiges Image auf. Diese Schritte gelten für **Überwachung** in `~/Applications`. Für geschützte Installationen gilt die [Systemanleitung](../CONTROL.md).

- Beende Boreal, [prüfe das neue Image](../SECURITY.md), öffne **Boreal Installer** und wähle **Boreal aktualisieren**. Verschiebe die Sicherung unter `~/Applications/.Boreal.previous` vor dem nächsten Update an einen anderen Ort.
- Beende Boreal und wähle im Installer **Aktionen** → **Update rückgängig machen**. Die aktuelle Version wird zur Sicherung.
- Deaktiviere **Bei der Anmeldung öffnen**, beende Boreal und wähle **Aktionen** → **Boreal entfernen…**. Einstellungen und Sicherungen bleiben erhalten.

## Kompatibilität melden

Öffne [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml). Berichte von lüfterlosen Macs und Intel-Macs helfen besonders. Beachte die [Hinweise](../COMPATIBILITY.md#share-a-result) und lass Seriennummern, Benutzernamen und persönliche Daten weg.

[Zurück zu Boreal](../README.md) | [Versionshinweise](../CHANGELOG.md) | [Sicherheitsproblem melden](../SECURITY.md#reporting)
