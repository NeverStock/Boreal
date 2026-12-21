// SPDX-License-Identifier: GPL-3.0-only
import Foundation

enum Notice: String,CaseIterable,Codable {
    case serviceUnavailable, otherController, unknownBuild, releaseFailed, speedFailed
    case stale, disconnected, restartMac, testPassedActive, testPassed, testFailed, loginError
}

// Each message has an exhaustive switch. Missing translations fail at build
// time. Numbers and interpolated values never pass through a format string
// supplied by a translation file.
extension Strings {
    private static let locales = Dictionary(uniqueKeysWithValues:
        allCases.map { ($0, Locale(identifier: $0.rawValue)) })
    var locale: Locale { Self.locales[self]! }

    func decimal(_ value: Double) -> String {
        let s = String(format: "%.1f", value)
        let separator = locale.decimalSeparator ?? "."
        return separator == "." ? s : s.replacingOccurrences(of: ".", with: separator)
    }
    func rpm(_ value: Int) -> String {
        guard value >= 1000 else { return String(value) }
        let separator = self == .ru ? "\u{202F}" : (locale.groupingSeparator ?? "")
        return String(value / 1000) + separator + String(format: "%03d", value % 1000)
    }
    func degrees(_ value: Double) -> String {
        (value.rounded() == value ? String(Int(value)) : decimal(value)) + " °C"
    }
    func percent(_ value: Int) -> String {
        self == .tr ? "%\(value)" : String(value) + percentUnit
    }
    private var percentUnit: String {
        switch self {
        case .de, .ru, .fr, .uk, .es: return " %"
        default: return "%"
        }
    }

    func notice(_ message: Notice) -> String {
        switch message {
        case .serviceUnavailable: return serviceUnavailable
        case .otherController: return otherController
        case .unknownBuild: return unknownBuild
        case .releaseFailed: return releaseFailed
        case .speedFailed: return speedFailed
        case .stale: return stale
        case .disconnected: return disconnected
        case .restartMac: return restartMac
        case .testPassedActive: return testPassedActive
        case .testPassed: return testPassed
        case .testFailed: return testFailed
        case .loginError: return loginError
        }
    }
}

// Service and test notices
extension Strings {
    private var serviceUnavailable: String {
        switch self {
        case .en: return "The Boreal service is unavailable. Check the background activity permission in System Settings."
        case .ru: return "Служба Boreal недоступна. Проверьте разрешение фоновой работы в настройках macOS."
        case .de: return "Boreal-Dienst nicht verfügbar. Prüfe die Hintergrundaktivität in den Systemeinstellungen."
        case .es: return "El servicio de Boreal no está disponible. Revisa el permiso de actividad en segundo plano en Ajustes del Sistema."
        case .fr: return "Service Boreal indisponible. Vérifiez les autorisations d’activité en arrière-plan dans Réglages Système."
        case .it: return "Servizio Boreal non disponibile. Controlla il permesso di attività in background in Impostazioni di Sistema."
        case .pl: return "Usługa Boreal jest niedostępna. Sprawdź zgodę na działanie w tle w Ustawieniach systemowych."
        case .pt: return "Serviço Boreal indisponível. Verifique a permissão de atividade em segundo plano nas definições do macOS."
        case .tr: return "Boreal servisine ulaşılamıyor. Sistem Ayarları’nda arka planda çalışma iznini denetleyin."
        case .uk: return "Служба Boreal недоступна. Перевірте дозвіл на фонову роботу в параметрах macOS."
        case .hy: return "Boreal ծառայությունն անհասանելի է։ Ստուգեք ֆոնային աշխատանքի թույլտվությունը macOS-ի կարգավորումներում։"
        case .hi: return "Boreal सेवा उपलब्ध नहीं है। सिस्टम सेटिंग्ज़ में बैकग्राउंड गतिविधि की अनुमति जाँचें।"
        case .zhHans: return "Boreal 服务不可用。请在“系统设置”中检查后台活动权限。"
        case .zhHant: return "Boreal 服務無法使用。請在「系統設定」中檢查背景活動權限。"
        case .ja: return "Borealのサービスを利用できません。システム設定でバックグラウンド動作の許可を確認してください。"
        case .ko: return "Boreal 서비스를 사용할 수 없습니다. 시스템 설정에서 백그라운드 활동 권한을 확인하세요."
        }
    }
    private var otherController: String {
        switch self {
        case .en: return "Another app is controlling the fans. Turn it off first."
        case .ru: return "Работает другой контроллер вентиляторов. Отключите его."
        case .de: return "Eine andere App steuert die Lüfter. Deaktiviere sie zuerst."
        case .es: return "Otra app controla los ventiladores. Desactívala primero."
        case .fr: return "Une autre app contrôle les ventilateurs. Désactivez-la d’abord."
        case .it: return "Un’altra app controlla le ventole. Prima disattivala."
        case .pl: return "Inna aplikacja steruje wentylatorami. Najpierw ją wyłącz."
        case .pt: return "Outra aplicação controla as ventoinhas. Desative-a primeiro."
        case .tr: return "Fanları başka bir uygulama yönetiyor. Önce onu kapatın."
        case .uk: return "Вентиляторами керує інша програма. Спочатку вимкніть її."
        case .hy: return "Մեկ այլ ծրագիր է կառավարում օդափոխիչները։ Նախ անջատեք այն։"
        case .hi: return "दूसरा ऐप पंखों को नियंत्रित कर रहा है। पहले उसे बंद करें।"
        case .zhHans: return "其他应用正在控制风扇，请先将其关闭。"
        case .zhHant: return "其他App正在控制風扇，請先將其關閉。"
        case .ja: return "別のアプリがファンを制御しています。先にそのアプリを停止してください。"
        case .ko: return "다른 앱이 팬을 제어하고 있습니다. 먼저 해당 앱을 끄세요."
        }
    }
    private var unknownBuild: String {
        switch self {
        case .en: return "The service doesn’t recognize this build of Boreal. Reinstall the app."
        case .ru: return "Служба не распознала эту сборку Boreal. Повторите установку."
        case .de: return "Der Dienst erkennt diese Boreal-Version nicht. Installiere die App erneut."
        case .es: return "El servicio no reconoce esta versión de Boreal. Vuelve a instalar la app."
        case .fr: return "Le service ne reconnaît pas cette version de Boreal. Réinstallez l’app."
        case .it: return "Il servizio non riconosce questa versione di Boreal. Reinstalla l’app."
        case .pl: return "Usługa nie rozpoznaje tej wersji Boreal. Zainstaluj aplikację ponownie."
        case .pt: return "O serviço não reconhece esta versão do Boreal. Reinstale a aplicação."
        case .tr: return "Servis bu Boreal sürümünü tanımıyor. Uygulamayı yeniden yükleyin."
        case .uk: return "Служба не розпізнала цю версію Boreal. Повторіть інсталяцію."
        case .hy: return "Ծառայությունը չի ճանաչում Boreal-ի այս տարբերակը։ Նորից տեղադրեք ծրագիրը։"
        case .hi: return "सेवा Boreal के इस संस्करण को नहीं पहचान सकी। ऐप फिर से इंस्टॉल करें।"
        case .zhHans: return "服务无法识别此版本的 Boreal，请重新安装应用。"
        case .zhHant: return "服務無法辨識此版本的 Boreal，請重新安裝App。"
        case .ja: return "このバージョンのBorealをサービスが認識できません。再インストールしてください。"
        case .ko: return "서비스가 이 버전의 Boreal을 인식하지 못합니다. 앱을 다시 설치하세요."
        }
    }
    private var releaseFailed: String {
        switch self {
        case .en: return "Couldn’t confirm that macOS regained control. Check the fans and restart your Mac."
        case .ru: return "Возврат управления не подтверждён. Проверьте вентиляторы и перезагрузите Mac."
        case .de: return "Rückgabe an macOS nicht bestätigt. Prüfe die Lüfter und starte den Mac neu."
        case .es: return "No se confirmó la devolución del control a macOS. Revisa los ventiladores y reinicia el Mac."
        case .fr: return "Retour à macOS non confirmé. Vérifiez les ventilateurs et redémarrez le Mac."
        case .it: return "Restituzione del controllo a macOS non confermata. Controlla le ventole e riavvia il Mac."
        case .pl: return "Nie potwierdzono przekazania sterowania do macOS. Sprawdź wentylatory i uruchom Maca ponownie."
        case .pt: return "Não foi possível confirmar a devolução do controlo ao macOS. Verifique as ventoinhas e reinicie o Mac."
        case .tr: return "Denetimin macOS’e döndüğü doğrulanamadı. Fanları kontrol edip Mac’i yeniden başlatın."
        case .uk: return "Повернення керування не підтверджено. Перевірте вентилятори й перезапустіть Mac."
        case .hy: return "Կառավարման վերադարձը macOS-ին չի հաստատվել։ Ստուգեք օդափոխիչները և վերագործարկեք Mac-ը։"
        case .hi: return "macOS को नियंत्रण लौटने की पुष्टि नहीं हुई। पंखे जाँचें और Mac को रीस्टार्ट करें।"
        case .zhHans: return "无法确认 macOS 已接管。请检查风扇并重新启动 Mac。"
        case .zhHant: return "無法確認 macOS 已接管。請檢查風扇並重新啟動 Mac。"
        case .ja: return "macOSに制御が戻ったことを確認できません。ファンを確認してMacを再起動してください。"
        case .ko: return "macOS로 제어가 돌아갔는지 확인할 수 없습니다. 팬을 확인하고 Mac을 재시동하세요."
        }
    }
    private var speedFailed: String {
        switch self {
        case .en: return "The controller didn’t confirm the fan speed. Check the fan mode."
        case .ru: return "Контроллер не подтвердил обороты. Проверьте режим вентиляторов."
        case .de: return "Drehzahl nicht bestätigt. Prüfe den Lüftermodus."
        case .es: return "El controlador no confirmó la velocidad. Revisa el modo de los ventiladores."
        case .fr: return "Vitesse non confirmée. Vérifiez le mode des ventilateurs."
        case .it: return "Velocità non confermata. Controlla la modalità delle ventole."
        case .pl: return "Kontroler nie potwierdził obrotów. Sprawdź tryb wentylatorów."
        case .pt: return "Velocidade não confirmada. Verifique o modo das ventoinhas."
        case .tr: return "Fan hızı doğrulanamadı. Fan modunu kontrol edin."
        case .uk: return "Контролер не підтвердив оберти. Перевірте режим вентиляторів."
        case .hy: return "Պտույտների արագությունը չի հաստատվել։ Ստուգեք օդափոխիչների ռեժիմը։"
        case .hi: return "नियंत्रक ने गति की पुष्टि नहीं की। पंखों का मोड जाँचें।"
        case .zhHans: return "控制器未确认转速，请检查风扇模式。"
        case .zhHant: return "控制器未確認轉速，請檢查風扇模式。"
        case .ja: return "回転数を確認できません。ファンのモードを確認してください。"
        case .ko: return "제어기가 회전 속도를 확인하지 못했습니다. 팬 모드를 확인하세요."
        }
    }
    private var stale: String {
        switch self {
        case .en: return "Waiting for new sensor readings."
        case .ru: return "Ожидание свежих данных от датчиков."
        case .de: return "Warten auf neue Sensordaten."
        case .es: return "Esperando nuevas lecturas."
        case .fr: return "En attente de nouvelles mesures."
        case .it: return "In attesa di nuove letture."
        case .pl: return "Oczekiwanie na nowe odczyty."
        case .pt: return "A aguardar novas leituras."
        case .tr: return "Yeni sensör verileri bekleniyor."
        case .uk: return "Очікування нових показів датчиків."
        case .hy: return "Սպասում ենք տվիչների նոր տվյալներին։"
        case .hi: return "सेंसर के नए डेटा की प्रतीक्षा है।"
        case .zhHans: return "正在等待传感器更新读数。"
        case .zhHant: return "正在等待感測器更新讀數。"
        case .ja: return "センサーの更新を待っています。"
        case .ko: return "새 센서 값을 기다리는 중입니다."
        }
    }
    private var disconnected: String {
        switch self {
        case .en: return "Lost connection to the service. Boreal will retry."
        case .ru: return "Связь со службой прервана. Boreal повторит подключение."
        case .de: return "Verbindung zum Dienst verloren. Boreal versucht es erneut."
        case .es: return "Se perdió la conexión con el servicio. Boreal volverá a intentarlo."
        case .fr: return "Connexion au service perdue. Boreal va réessayer."
        case .it: return "Connessione al servizio persa. Boreal riproverà."
        case .pl: return "Utracono połączenie z usługą. Boreal spróbuje ponownie."
        case .pt: return "Ligação ao serviço interrompida. O Boreal vai tentar novamente."
        case .tr: return "Servis bağlantısı kesildi. Boreal yeniden deneyecek."
        case .uk: return "Зв’язок зі службою втрачено. Boreal повторить спробу."
        case .hy: return "Կապը ծառայության հետ ընդհատվել է։ Boreal-ը նորից կփորձի։"
        case .hi: return "सेवा से कनेक्शन टूट गया। Boreal फिर कोशिश करेगा।"
        case .zhHans: return "与服务的连接已中断，Boreal 将重试。"
        case .zhHant: return "與服務的連線已中斷，Boreal 將重試。"
        case .ja: return "サービスとの接続が切れました。再接続します。"
        case .ko: return "서비스 연결이 끊겼습니다. 다시 연결합니다."
        }
    }
    private var restartMac: String {
        switch self {
        case .en: return "Couldn’t confirm that macOS regained control. Restart your Mac."
        case .ru: return "Возврат управления не подтверждён. Перезагрузите Mac."
        case .de: return "Rückgabe an macOS nicht bestätigt. Starte den Mac neu."
        case .es: return "No se confirmó la devolución del control a macOS. Reinicia el Mac."
        case .fr: return "Retour à macOS non confirmé. Redémarrez le Mac."
        case .it: return "Restituzione del controllo a macOS non confermata. Riavvia il Mac."
        case .pl: return "Nie potwierdzono przekazania sterowania do macOS. Uruchom Maca ponownie."
        case .pt: return "Devolução do controlo ao macOS não confirmada. Reinicie o Mac."
        case .tr: return "Denetimin macOS’e döndüğü doğrulanamadı. Mac’i yeniden başlatın."
        case .uk: return "Повернення керування не підтверджено. Перезапустіть Mac."
        case .hy: return "Կառավարման վերադարձը չի հաստատվել։ Վերագործարկեք Mac-ը։"
        case .hi: return "नियंत्रण लौटने की पुष्टि नहीं हुई। Mac को रीस्टार्ट करें।"
        case .zhHans: return "无法确认 macOS 已接管。请重新启动 Mac。"
        case .zhHant: return "無法確認 macOS 已接管。請重新啟動 Mac。"
        case .ja: return "macOSに制御が戻ったことを確認できません。Macを再起動してください。"
        case .ko: return "macOS로 제어가 돌아갔는지 확인할 수 없습니다. Mac을 재시동하세요."
        }
    }
    private var testPassedActive: String {
        switch self {
        case .en: return "Fan speed increased as expected. Auto cooling is still on."
        case .ru: return "Разгон подтверждён. Автоохлаждение продолжает работу."
        case .de: return "Drehzahlanstieg bestätigt. Die automatische Kühlung bleibt aktiv."
        case .es: return "Aceleración confirmada. La refrigeración automática sigue activa."
        case .fr: return "Accélération confirmée. Le refroidissement automatique reste actif."
        case .it: return "Accelerazione confermata. Il raffreddamento automatico resta attivo."
        case .pl: return "Wzrost obrotów potwierdzony. Automatyczne chłodzenie nadal działa."
        case .pt: return "Aceleração confirmada. O arrefecimento automático continua ativo."
        case .tr: return "Hız artışı doğrulandı. Otomatik soğutma sürüyor."
        case .uk: return "Розгін підтверджено. Автоматичне охолодження триває."
        case .hy: return "Արագացումը հաստատվել է։ Ինքնաշխատ հովացումը շարունակվում է։"
        case .hi: return "गति बढ़ने की पुष्टि हुई। अपने आप ठंडा करने की सुविधा चालू है।"
        case .zhHans: return "已确认风扇加速，自动散热继续运行。"
        case .zhHant: return "已確認風扇加速，自動散熱繼續執行。"
        case .ja: return "回転数の上昇を確認しました。自動冷却を継続します。"
        case .ko: return "팬 가속이 확인되었습니다. 자동 냉각을 계속합니다."
        }
    }
    private var testPassed: String {
        switch self {
        case .en: return "Test passed. macOS is back in control."
        case .ru: return "Тест пройден. Управление вернулось macOS."
        case .de: return "Test bestanden. macOS steuert die Lüfter wieder."
        case .es: return "Prueba superada. macOS ha recuperado el control."
        case .fr: return "Test réussi. macOS a repris le contrôle."
        case .it: return "Test superato. macOS ha ripreso il controllo."
        case .pl: return "Test zakończony pomyślnie. macOS znów steruje wentylatorami."
        case .pt: return "Teste concluído com êxito. O macOS retomou o controlo."
        case .tr: return "Test başarılı. Denetim macOS’e döndü."
        case .uk: return "Тест пройдено. Керування повернуто macOS."
        case .hy: return "Փորձարկումը հաջողվեց։ Կառավարումը վերադարձվել է macOS-ին։"
        case .hi: return "परीक्षण सफल रहा। नियंत्रण वापस macOS के पास है।"
        case .zhHans: return "测试通过，macOS 已重新接管。"
        case .zhHant: return "測試通過，macOS 已重新接管。"
        case .ja: return "テストに成功しました。macOSに制御が戻りました。"
        case .ko: return "테스트를 통과했습니다. macOS가 다시 제어합니다."
        }
    }
    private var testFailed: String {
        switch self {
        case .en: return "Couldn’t confirm that fan speed increased."
        case .ru: return "Разгон не подтверждён."
        case .de: return "Drehzahlanstieg nicht bestätigt."
        case .es: return "No se pudo confirmar la aceleración."
        case .fr: return "Accélération non confirmée."
        case .it: return "Accelerazione non confermata."
        case .pl: return "Nie potwierdzono wzrostu obrotów."
        case .pt: return "Aceleração não confirmada."
        case .tr: return "Hız artışı doğrulanamadı."
        case .uk: return "Розгін не підтверджено."
        case .hy: return "Արագացումը չի հաստատվել։"
        case .hi: return "गति बढ़ने की पुष्टि नहीं हुई।"
        case .zhHans: return "无法确认风扇加速。"
        case .zhHant: return "無法確認風扇加速。"
        case .ja: return "回転数の上昇を確認できません。"
        case .ko: return "팬 가속을 확인할 수 없습니다."
        }
    }
}

// Appearance, chart and preferences
extension Strings {
    var light: String {
        switch self {
        case .en: return "Light"
        case .ru: return "Светлая"
        case .de: return "Hell"
        case .es: return "Claro"
        case .fr: return "Clair"
        case .it: return "Chiaro"
        case .pl: return "Jasny"
        case .pt: return "Claro"
        case .tr: return "Açık"
        case .uk: return "Світла"
        case .hy: return "Բաց"
        case .hi: return "हल्का"
        case .zhHans: return "浅色"
        case .zhHant: return "淺色"
        case .ja: return "ライト"
        case .ko: return "라이트"
        }
    }
    var dark: String {
        switch self {
        case .en: return "Dark"
        case .ru: return "Тёмная"
        case .de: return "Dunkel"
        case .es: return "Oscuro"
        case .fr: return "Sombre"
        case .it: return "Scuro"
        case .pl: return "Ciemny"
        case .pt: return "Escuro"
        case .tr: return "Koyu"
        case .uk: return "Темна"
        case .hy: return "Մուգ"
        case .hi: return "गहरा"
        case .zhHans: return "深色"
        case .zhHant: return "深色"
        case .ja: return "ダーク"
        case .ko: return "다크"
        }
    }
    var decrease: String {
        switch self {
        case .en: return "Decrease "
        case .ru: return "Уменьшить "
        case .de: return "Verringern "
        case .es: return "Reducir "
        case .fr: return "Diminuer "
        case .it: return "Riduci "
        case .pl: return "Zmniejsz "
        case .pt: return "Diminuir "
        case .tr: return "Azalt "
        case .uk: return "Зменшити "
        case .hy: return "Նվազեցնել "
        case .hi: return "घटाएँ "
        case .zhHans: return "降低"
        case .zhHant: return "降低"
        case .ja: return "下げる"
        case .ko: return "낮추기 "
        }
    }
    var increase: String {
        switch self {
        case .en: return "Increase "
        case .ru: return "Увеличить "
        case .de: return "Erhöhen "
        case .es: return "Aumentar "
        case .fr: return "Augmenter "
        case .it: return "Aumenta "
        case .pl: return "Zwiększ "
        case .pt: return "Aumentar "
        case .tr: return "Artır "
        case .uk: return "Збільшити "
        case .hy: return "Ավելացնել "
        case .hi: return "बढ़ाएँ "
        case .zhHans: return "提高"
        case .zhHant: return "提高"
        case .ja: return "上げる"
        case .ko: return "높이기 "
        }
    }
    var now: String {
        switch self {
        case .en: return "Now"
        case .ru: return "Сейчас"
        case .de: return "Jetzt"
        case .es: return "Ahora"
        case .fr: return "Maintenant"
        case .it: return "Ora"
        case .pl: return "Teraz"
        case .pt: return "Agora"
        case .tr: return "Şimdi"
        case .uk: return "Зараз"
        case .hy: return "Հիմա"
        case .hi: return "अभी"
        case .zhHans: return "现在"
        case .zhHant: return "現在"
        case .ja: return "現在"
        case .ko: return "현재"
        }
    }
    func secondsAgo(_ seconds: Int) -> String {
        switch self {
        case .en: return "−\(seconds) s"
        case .ru: return "−\(seconds) с"
        case .de: return "−\(seconds) s"
        case .es: return "−\(seconds) s"
        case .fr: return "−\(seconds) s"
        case .it: return "−\(seconds) s"
        case .pl: return "−\(seconds) s"
        case .pt: return "−\(seconds) s"
        case .tr: return "−\(seconds) sn"
        case .uk: return "−\(seconds) с"
        case .hy: return "−\(seconds) վ"
        case .hi: return "−\(seconds) से॰"
        case .zhHans: return "−\(seconds) 秒"
        case .zhHant: return "−\(seconds) 秒"
        case .ja: return "−\(seconds) 秒"
        case .ko: return "−\(seconds)초"
        }
    }
    var noSamples: String {
        switch self {
        case .en: return "Waiting for data"
        case .ru: return "Ожидание данных"
        case .de: return "Warten auf Daten"
        case .es: return "Esperando datos"
        case .fr: return "En attente de données"
        case .it: return "In attesa di dati"
        case .pl: return "Oczekiwanie na dane"
        case .pt: return "A aguardar dados"
        case .tr: return "Veri bekleniyor"
        case .uk: return "Очікування даних"
        case .hy: return "Սպասում ենք տվյալների"
        case .hi: return "डेटा की प्रतीक्षा है"
        case .zhHans: return "正在等待数据"
        case .zhHant: return "正在等待資料"
        case .ja: return "データ待ち"
        case .ko: return "데이터 대기 중"
        }
    }
    var collecting: String {
        switch self {
        case .en: return "Collecting data"
        case .ru: return "Собираем историю"
        case .de: return "Daten werden erfasst"
        case .es: return "Recopilando datos"
        case .fr: return "Collecte des données"
        case .it: return "Raccolta dati"
        case .pl: return "Zbieranie danych"
        case .pt: return "A recolher dados"
        case .tr: return "Veriler toplanıyor"
        case .uk: return "Збираємо дані"
        case .hy: return "Տվյալների հավաքում"
        case .hi: return "डेटा इकट्ठा हो रहा है"
        case .zhHans: return "正在收集数据"
        case .zhHant: return "正在收集資料"
        case .ja: return "データを収集中"
        case .ko: return "데이터 수집 중"
        }
    }
    var chart: String {
        switch self {
        case .en: return "Temperatures over the last minute."
        case .ru: return "Температуры за минуту."
        case .de: return "Temperaturen der letzten Minute."
        case .es: return "Temperaturas del último minuto."
        case .fr: return "Températures de la dernière minute."
        case .it: return "Temperature dell’ultimo minuto."
        case .pl: return "Temperatury z ostatniej minuty."
        case .pt: return "Temperaturas do último minuto."
        case .tr: return "Son bir dakikadaki sıcaklıklar."
        case .uk: return "Температури за останню хвилину."
        case .hy: return "Վերջին րոպեի ջերմաստիճանները։"
        case .hi: return "पिछले एक मिनट का तापमान।"
        case .zhHans: return "过去一分钟的温度。"
        case .zhHant: return "過去一分鐘的溫度。"
        case .ja: return "直近1分間の温度。"
        case .ko: return "최근 1분간 온도."
        }
    }
    func chartThreshold(_ threshold: Int) -> String {
        switch self {
        case .en: return " Threshold \(threshold) degrees."
        case .ru: return " Порог \(threshold) градусов."
        case .de: return " Schwelle \(threshold) Grad."
        case .es: return " Umbral de \(threshold) grados."
        case .fr: return " Seuil de \(threshold) degrés."
        case .it: return " Soglia di \(threshold) gradi."
        case .pl: return " Próg \(threshold) stopni."
        case .pt: return " Limite de \(threshold) graus."
        case .tr: return " Eşik \(threshold) derece."
        case .uk: return " Поріг \(threshold) градусів."
        case .hy: return " Շեմը՝ \(threshold) աստիճան։"
        case .hi: return " सीमा \(threshold) डिग्री।"
        case .zhHans: return "阈值为 \(threshold) 度。"
        case .zhHant: return "臨界值為 \(threshold) 度。"
        case .ja: return "しきい値は\(threshold)度です。"
        case .ko: return " 기준 온도 \(threshold)도."
        }
    }
    var settings: String {
        switch self {
        case .en: return "Settings"
        case .ru: return "Настройки"
        case .de: return "Einstellungen"
        case .es: return "Ajustes"
        case .fr: return "Réglages"
        case .it: return "Impostazioni"
        case .pl: return "Ustawienia"
        case .pt: return "Definições"
        case .tr: return "Ayarlar"
        case .uk: return "Параметри"
        case .hy: return "Կարգավորումներ"
        case .hi: return "सेटिंग्ज़"
        case .zhHans: return "设置"
        case .zhHant: return "設定"
        case .ja: return "設定"
        case .ko: return "설정"
        }
    }
    var launchAtLogin: String {
        switch self {
        case .en: return "Open at login"
        case .ru: return "Запускать при входе в macOS"
        case .de: return "Bei der Anmeldung öffnen"
        case .es: return "Abrir al iniciar sesión"
        case .fr: return "Ouvrir à la connexion"
        case .it: return "Apri al login"
        case .pl: return "Otwieraj po zalogowaniu"
        case .pt: return "Abrir ao iniciar sessão"
        case .tr: return "Oturum açıldığında başlat"
        case .uk: return "Відкривати під час входу в macOS"
        case .hy: return "Բացել մուտք գործելիս"
        case .hi: return "लॉगिन पर खोलें"
        case .zhHans: return "登录时打开"
        case .zhHant: return "登入時打開"
        case .ja: return "ログイン時に開く"
        case .ko: return "로그인 시 열기"
        }
    }
    var showPower: String {
        switch self {
        case .en: return "Show SoC power in the menu bar"
        case .ru: return "Мощность SoC в строке меню"
        case .de: return "SoC-Leistung in der Menüleiste"
        case .es: return "Potencia del SoC en la barra de menús"
        case .fr: return "Puissance du SoC dans la barre des menus"
        case .it: return "Potenza del SoC nella barra dei menu"
        case .pl: return "Moc SoC na pasku menu"
        case .pt: return "Potência do SoC na barra de menus"
        case .tr: return "Menü çubuğunda SoC gücünü göster"
        case .uk: return "Потужність SoC у смузі меню"
        case .hy: return "Ցույց տալ SoC-ի հզորությունը ցանկի տողում"
        case .hi: return "मेनू बार में SoC की पावर दिखाएँ"
        case .zhHans: return "在菜单栏显示 SoC 功耗"
        case .zhHant: return "在選單列顯示 SoC 功耗"
        case .ja: return "メニューバーにSoC電力を表示"
        case .ko: return "메뉴 막대에 SoC 전력 표시"
        }
    }
    var appearance: String {
        switch self {
        case .en: return "Appearance"
        case .ru: return "Тема оформления"
        case .de: return "Erscheinungsbild"
        case .es: return "Aspecto"
        case .fr: return "Apparence"
        case .it: return "Aspetto"
        case .pl: return "Wygląd"
        case .pt: return "Aspeto"
        case .tr: return "Görünüm"
        case .uk: return "Вигляд"
        case .hy: return "Տեսք"
        case .hi: return "रूप"
        case .zhHans: return "外观"
        case .zhHant: return "外觀"
        case .ja: return "外観"
        case .ko: return "화면 모드"
        }
    }
    var closeHint: String {
        switch self {
        case .en: return "When you close the window, Boreal stays in the menu bar. Press ⌘Q to quit."
        case .ru: return "При закрытии окна Boreal остаётся в строке меню. Чтобы завершить работу, нажмите ⌘Q."
        case .de: return "Boreal bleibt nach dem Schließen des Fensters in der Menüleiste. Beenden mit ⌘Q."
        case .es: return "Al cerrar la ventana, Boreal permanece en la barra de menús. Pulsa ⌘Q para salir."
        case .fr: return "Boreal reste dans la barre des menus après la fermeture de la fenêtre. Pour quitter, appuyez sur ⌘Q."
        case .it: return "Quando chiudi la finestra, Boreal rimane nella barra dei menu. Premi ⌘Q per uscire."
        case .pl: return "Po zamknięciu okna Boreal pozostaje na pasku menu. Naciśnij ⌘Q, aby zakończyć."
        case .pt: return "Ao fechar a janela, o Boreal permanece na barra de menus. Prima ⌘Q para sair."
        case .tr: return "Pencereyi kapattığınızda Boreal menü çubuğunda kalır. Çıkmak için ⌘Q tuşlarına basın."
        case .uk: return "Після закриття вікна Boreal залишається в смузі меню. Щоб вийти, натисніть ⌘Q."
        case .hy: return "Պատուհանը փակելիս Boreal-ը մնում է ցանկի տողում։ Դուրս գալու համար սեղմեք ⌘Q։"
        case .hi: return "विंडो बंद करने पर भी Boreal मेनू बार में रहता है। ऐप बंद करने के लिए ⌘Q दबाएँ।"
        case .zhHans: return "关闭窗口后，Boreal 仍会在菜单栏中运行。按 ⌘Q 退出。"
        case .zhHant: return "關閉視窗後，Boreal 仍會在選單列中執行。按 ⌘Q 結束。"
        case .ja: return "ウインドウを閉じてもBorealはメニューバーに残ります。終了するには⌘Qを押してください。"
        case .ko: return "창을 닫아도 Boreal은 메뉴 막대에 남습니다. 종료하려면 ⌘Q를 누르세요."
        }
    }
    var quit: String {
        switch self {
        case .en: return "Quit Boreal"
        case .ru: return "Выйти из Boreal"
        case .de: return "Boreal beenden"
        case .es: return "Salir de Boreal"
        case .fr: return "Quitter Boreal"
        case .it: return "Esci da Boreal"
        case .pl: return "Zakończ Boreal"
        case .pt: return "Sair do Boreal"
        case .tr: return "Boreal’dan Çık"
        case .uk: return "Вийти з Boreal"
        case .hy: return "Դուրս գալ Boreal-ից"
        case .hi: return "Boreal बंद करें"
        case .zhHans: return "退出 Boreal"
        case .zhHant: return "結束 Boreal"
        case .ja: return "Borealを終了"
        case .ko: return "Boreal 종료"
        }
    }
}

// Fans and status
extension Strings {
    var rpmUnit: String {
        switch self {
        case .en: return "RPM"
        case .ru: return "об/мин"
        case .de: return "U/min"
        case .es: return "rpm"
        case .fr: return "tr/min"
        case .it: return "giri/min"
        case .pl: return "obr./min"
        case .pt: return "rpm"
        case .tr: return "dev/dk"
        case .uk: return "об/хв"
        case .hy: return "պտ/ր"
        case .hi: return "RPM"
        case .zhHans: return "转/分"
        case .zhHant: return "轉/分"
        case .ja: return "rpm"
        case .ko: return "RPM"
        }
    }
    var fan: String {
        switch self {
        case .en: return "Fan"
        case .ru: return "Вентилятор"
        case .de: return "Lüfter"
        case .es: return "Ventilador"
        case .fr: return "Ventilateur"
        case .it: return "Ventola"
        case .pl: return "Wentylator"
        case .pt: return "Ventoinha"
        case .tr: return "Fan"
        case .uk: return "Вентилятор"
        case .hy: return "Օդափոխիչ"
        case .hi: return "पंखा"
        case .zhHans: return "风扇"
        case .zhHant: return "風扇"
        case .ja: return "ファン"
        case .ko: return "팬"
        }
    }
    var left: String {
        switch self {
        case .en: return "Left"
        case .ru: return "Левый"
        case .de: return "Links"
        case .es: return "Izquierdo"
        case .fr: return "Gauche"
        case .it: return "Sinistra"
        case .pl: return "Lewy"
        case .pt: return "Esquerda"
        case .tr: return "Sol"
        case .uk: return "Лівий"
        case .hy: return "Ձախ"
        case .hi: return "बायाँ"
        case .zhHans: return "左侧"
        case .zhHant: return "左側"
        case .ja: return "左"
        case .ko: return "왼쪽"
        }
    }
    var right: String {
        switch self {
        case .en: return "Right"
        case .ru: return "Правый"
        case .de: return "Rechts"
        case .es: return "Derecho"
        case .fr: return "Droite"
        case .it: return "Destra"
        case .pl: return "Prawy"
        case .pt: return "Direita"
        case .tr: return "Sağ"
        case .uk: return "Правий"
        case .hy: return "Աջ"
        case .hi: return "दायाँ"
        case .zhHans: return "右侧"
        case .zhHant: return "右側"
        case .ja: return "右"
        case .ko: return "오른쪽"
        }
    }
    var fans: String {
        switch self {
        case .en: return "Fans"
        case .ru: return "Вентиляторы"
        case .de: return "Lüfter"
        case .es: return "Ventiladores"
        case .fr: return "Ventilateurs"
        case .it: return "Ventole"
        case .pl: return "Wentylatory"
        case .pt: return "Ventoinhas"
        case .tr: return "Fanlar"
        case .uk: return "Вентилятори"
        case .hy: return "Օդափոխիչներ"
        case .hi: return "पंखे"
        case .zhHans: return "风扇"
        case .zhHant: return "風扇"
        case .ja: return "ファン"
        case .ko: return "팬"
        }
    }
    var previousFans: String {
        switch self {
        case .en: return "Previous fans"
        case .ru: return "Предыдущие вентиляторы"
        case .de: return "Vorherige Lüfter"
        case .es: return "Ventiladores anteriores"
        case .fr: return "Ventilateurs précédents"
        case .it: return "Ventole precedenti"
        case .pl: return "Poprzednie wentylatory"
        case .pt: return "Ventoinhas anteriores"
        case .tr: return "Önceki fanlar"
        case .uk: return "Попередні вентилятори"
        case .hy: return "Նախորդ օդափոխիչները"
        case .hi: return "पिछले पंखे"
        case .zhHans: return "上一组风扇"
        case .zhHant: return "上一組風扇"
        case .ja: return "前のファン"
        case .ko: return "이전 팬"
        }
    }
    func page(_ current: Int, _ total: Int) -> String {
        switch self {
        case .en: return "\(current) of \(total)"
        case .ru: return "\(current) из \(total)"
        case .de: return "\(current) von \(total)"
        case .es: return "\(current) de \(total)"
        case .fr: return "\(current) sur \(total)"
        case .it: return "\(current) di \(total)"
        case .pl: return "\(current) z \(total)"
        case .pt: return "\(current) de \(total)"
        case .tr: return "\(current) / \(total)"
        case .uk: return "\(current) з \(total)"
        case .hy: return "\(current) / \(total)"
        case .hi: return "\(total) में से \(current)"
        case .zhHans: return "第 \(current) 页，共 \(total) 页"
        case .zhHant: return "第 \(current) 頁，共 \(total) 頁"
        case .ja: return "\(current) / \(total)"
        case .ko: return "\(current) / \(total)"
        }
    }
    var nextFans: String {
        switch self {
        case .en: return "Next fans"
        case .ru: return "Следующие вентиляторы"
        case .de: return "Nächste Lüfter"
        case .es: return "Ventiladores siguientes"
        case .fr: return "Ventilateurs suivants"
        case .it: return "Ventole successive"
        case .pl: return "Następne wentylatory"
        case .pt: return "Ventoinhas seguintes"
        case .tr: return "Sonraki fanlar"
        case .uk: return "Наступні вентилятори"
        case .hy: return "Հաջորդ օդափոխիչները"
        case .hi: return "अगले पंखे"
        case .zhHans: return "下一组风扇"
        case .zhHant: return "下一組風扇"
        case .ja: return "次のファン"
        case .ko: return "다음 팬"
        }
    }
    func fanNumber(_ number: Int) -> String {
        switch self {
        case .en: return "Fan \(number)"
        case .ru: return "Вентилятор \(number)"
        case .de: return "Lüfter \(number)"
        case .es: return "Ventilador \(number)"
        case .fr: return "Ventilateur \(number)"
        case .it: return "Ventola \(number)"
        case .pl: return "Wentylator \(number)"
        case .pt: return "Ventoinha \(number)"
        case .tr: return "Fan \(number)"
        case .uk: return "Вентилятор \(number)"
        case .hy: return "Օդափոխիչ \(number)"
        case .hi: return "पंखा \(number)"
        case .zhHans: return "风扇 \(number)"
        case .zhHant: return "風扇 \(number)"
        case .ja: return "ファン \(number)"
        case .ko: return "팬 \(number)"
        }
    }
    var paused: String {
        switch self {
        case .en: return "Paused"
        case .ru: return "Пауза"
        case .de: return "Pause"
        case .es: return "En pausa"
        case .fr: return "En pause"
        case .it: return "In pausa"
        case .pl: return "Pauza"
        case .pt: return "Em pausa"
        case .tr: return "Duraklatıldı"
        case .uk: return "Пауза"
        case .hy: return "Դադար"
        case .hi: return "रुका हुआ"
        case .zhHans: return "已暂停"
        case .zhHant: return "已暫停"
        case .ja: return "一時停止"
        case .ko: return "일시 정지"
        }
    }
    var monitoring: String {
        switch self {
        case .en: return "Monitoring"
        case .ru: return "Мониторинг"
        case .de: return "Überwachung"
        case .es: return "Supervisión"
        case .fr: return "Suivi"
        case .it: return "Monitoraggio"
        case .pl: return "Monitorowanie"
        case .pt: return "Monitorização"
        case .tr: return "İzleme"
        case .uk: return "Моніторинг"
        case .hy: return "Դիտարկում"
        case .hi: return "निगरानी"
        case .zhHans: return "监测中"
        case .zhHant: return "監測中"
        case .ja: return "監視中"
        case .ko: return "모니터링"
        }
    }
    var manual: String {
        switch self {
        case .en: return "Manual mode"
        case .ru: return "Ручной режим"
        case .de: return "Manuell"
        case .es: return "Modo manual"
        case .fr: return "Mode manuel"
        case .it: return "Manuale"
        case .pl: return "Tryb ręczny"
        case .pt: return "Modo manual"
        case .tr: return "Elle denetim"
        case .uk: return "Ручний режим"
        case .hy: return "Ձեռքով"
        case .hi: return "मैनुअल मोड"
        case .zhHans: return "手动模式"
        case .zhHant: return "手動模式"
        case .ja: return "手動モード"
        case .ko: return "수동 모드"
        }
    }
    var connecting: String {
        switch self {
        case .en: return "Connecting"
        case .ru: return "Подключение"
        case .de: return "Verbinden"
        case .es: return "Conectando"
        case .fr: return "Connexion"
        case .it: return "Connessione"
        case .pl: return "Łączenie"
        case .pt: return "A ligar"
        case .tr: return "Bağlanıyor"
        case .uk: return "Під’єднання"
        case .hy: return "Միացում"
        case .hi: return "जुड़ रहा है"
        case .zhHans: return "正在连接"
        case .zhHant: return "正在連線"
        case .ja: return "接続中"
        case .ko: return "연결 중"
        }
    }
    var waiting: String {
        switch self {
        case .en: return "Waiting"
        case .ru: return "Ожидание"
        case .de: return "Warten"
        case .es: return "En espera"
        case .fr: return "En attente"
        case .it: return "In attesa"
        case .pl: return "Oczekiwanie"
        case .pt: return "Em espera"
        case .tr: return "Bekliyor"
        case .uk: return "Очікування"
        case .hy: return "Սպասում"
        case .hi: return "प्रतीक्षा"
        case .zhHans: return "等待中"
        case .zhHant: return "等待中"
        case .ja: return "待機中"
        case .ko: return "대기 중"
        }
    }
    var stopping: String {
        switch self {
        case .en: return "Stopping"
        case .ru: return "Отключение"
        case .de: return "Trennen"
        case .es: return "Desconectando"
        case .fr: return "Déconnexion"
        case .it: return "Disconnessione"
        case .pl: return "Rozłączanie"
        case .pt: return "A desligar"
        case .tr: return "Kapatılıyor"
        case .uk: return "Від’єднання"
        case .hy: return "Անջատում"
        case .hi: return "कनेक्शन बंद हो रहा है"
        case .zhHans: return "正在断开"
        case .zhHant: return "正在斷開"
        case .ja: return "切断中"
        case .ko: return "연결 해제 중"
        }
    }
    var noData: String {
        switch self {
        case .en: return "No data"
        case .ru: return "Нет данных"
        case .de: return "Keine Daten"
        case .es: return "Sin datos"
        case .fr: return "Aucune donnée"
        case .it: return "Nessun dato"
        case .pl: return "Brak danych"
        case .pt: return "Sem dados"
        case .tr: return "Veri yok"
        case .uk: return "Немає даних"
        case .hy: return "Տվյալներ չկան"
        case .hi: return "डेटा नहीं है"
        case .zhHans: return "暂无数据"
        case .zhHant: return "暫無資料"
        case .ja: return "データなし"
        case .ko: return "데이터 없음"
        }
    }
    func testTime(_ seconds: Int) -> String {
        switch self {
        case .en: return "Test \(seconds) s"
        case .ru: return "Тест \(seconds) с"
        case .de: return "Test \(seconds) s"
        case .es: return "Prueba \(seconds) s"
        case .fr: return "Test \(seconds) s"
        case .it: return "Test \(seconds) s"
        case .pl: return "Test \(seconds) s"
        case .pt: return "Teste \(seconds) s"
        case .tr: return "Test \(seconds) sn"
        case .uk: return "Тест \(seconds) с"
        case .hy: return "Փորձ՝ \(seconds) վ"
        case .hi: return "परीक्षण \(seconds) से॰"
        case .zhHans: return "测试 \(seconds) 秒"
        case .zhHant: return "測試 \(seconds) 秒"
        case .ja: return "テスト残り\(seconds)秒"
        case .ko: return "테스트 \(seconds)초"
        }
    }
    var loadCheck: String {
        switch self {
        case .en: return "Checking load"
        case .ru: return "Проверка нагрузки"
        case .de: return "Lastprüfung"
        case .es: return "Revisando carga"
        case .fr: return "Vérification"
        case .it: return "Verifica carico"
        case .pl: return "Kontrola obciążenia"
        case .pt: return "A verificar carga"
        case .tr: return "Yük denetimi"
        case .uk: return "Оцінка стану"
        case .hy: return "Բեռի ստուգում"
        case .hi: return "लोड की जाँच"
        case .zhHans: return "检查负载"
        case .zhHant: return "檢查負載"
        case .ja: return "負荷を確認中"
        case .ko: return "부하 확인 중"
        }
    }
    func returnTime(_ seconds: Int) -> String {
        switch self {
        case .en: return "Handoff in \(seconds) s"
        case .ru: return "Возврат через \(seconds) с"
        case .de: return "Rückgabe in \(seconds) s"
        case .es: return "Retorno en \(seconds) s"
        case .fr: return "Retour dans \(seconds) s"
        case .it: return "Ritorno tra \(seconds) s"
        case .pl: return "Powrót za \(seconds) s"
        case .pt: return "Retorno em \(seconds) s"
        case .tr: return "\(seconds) sn sonra devir"
        case .uk: return "Повернення за \(seconds) с"
        case .hy: return "Վերադարձ՝ \(seconds) վ-ից"
        case .hi: return "\(seconds) सेकंड में वापसी"
        case .zhHans: return "\(seconds) 秒后交还"
        case .zhHant: return "\(seconds) 秒後交還"
        case .ja: return "\(seconds)秒後に戻す"
        case .ko: return "\(seconds)초 후 복귀"
        }
    }
    func target(_ percent: Int) -> String {
        switch self {
        case .en: return "Boreal target \(percent)%"
        case .ru: return "Цель Boreal \(percent) %"
        case .de: return "Boreal-Ziel \(percent) %"
        case .es: return "Objetivo \(percent) %"
        case .fr: return "Cible Boreal \(percent) %"
        case .it: return "Obiettivo \(percent)%"
        case .pl: return "Cel Boreal \(percent)%"
        case .pt: return "Objetivo \(percent)%"
        case .tr: return "Hedef %\(percent)"
        case .uk: return "Ціль Boreal \(percent) %"
        case .hy: return "Նպատակ՝ \(percent)%"
        case .hi: return "लक्ष्य \(percent)%"
        case .zhHans: return "目标 \(percent)%"
        case .zhHant: return "目標 \(percent)%"
        case .ja: return "目標 \(percent)%"
        case .ko: return "목표 \(percent)%"
        }
    }
    var cooling: String {
        switch self {
        case .en: return "Boreal cooling"
        case .ru: return "Охлаждает Boreal"
        case .de: return "Boreal kühlt"
        case .es: return "Enfría Boreal"
        case .fr: return "Boreal refroidit"
        case .it: return "Gestisce Boreal"
        case .pl: return "Chłodzi Boreal"
        case .pt: return "Boreal ativo"
        case .tr: return "Boreal soğutuyor"
        case .uk: return "Охолоджує Boreal"
        case .hy: return "Հովացնում է Boreal-ը"
        case .hi: return "Boreal कूलिंग"
        case .zhHans: return "Boreal 散热中"
        case .zhHant: return "Boreal 散熱中"
        case .ja: return "Borealが冷却中"
        case .ko: return "Boreal 냉각 중"
        }
    }
    var macControl: String {
        switch self {
        case .en: return "macOS control"
        case .ru: return "Управляет macOS"
        case .de: return "macOS steuert"
        case .es: return "Control de macOS"
        case .fr: return "Géré par macOS"
        case .it: return "Gestisce macOS"
        case .pl: return "Steruje macOS"
        case .pt: return "Controlo macOS"
        case .tr: return "macOS yönetiyor"
        case .uk: return "Керує macOS"
        case .hy: return "Կառավարում է macOS-ը"
        case .hi: return "macOS का नियंत्रण"
        case .zhHans: return "macOS 控制中"
        case .zhHant: return "macOS 控制中"
        case .ja: return "macOSが制御中"
        case .ko: return "macOS 제어 중"
        }
    }
}

// Details and checks
extension Strings {
    var compatibility: String {
        switch self {
        case .en: return "\nBoreal can control fans only after compatibility has been verified for this Mac model."
        case .ru: return "\nУправление Boreal не включено. Для него нужна проверка совместимости этой модели."
        case .de: return "\nBoreal kann die Lüfter erst nach einer Kompatibilitätsprüfung für dieses Mac-Modell steuern."
        case .es: return "\nBoreal solo puede controlar los ventiladores tras verificar la compatibilidad de este modelo de Mac."
        case .fr: return "\nBoreal ne peut contrôler les ventilateurs qu’après vérification de la compatibilité de ce modèle de Mac."
        case .it: return "\nBoreal può controllare le ventole solo dopo la verifica della compatibilità di questo modello di Mac."
        case .pl: return "\nBoreal może sterować wentylatorami dopiero po sprawdzeniu zgodności tego modelu Maca."
        case .pt: return "\nO Boreal só pode controlar as ventoinhas após verificar a compatibilidade deste modelo de Mac."
        case .tr: return "\nBoreal, fanları yalnızca bu Mac modelinin uyumluluğu doğrulandıktan sonra yönetebilir."
        case .uk: return "\nBoreal може керувати вентиляторами лише після перевірки сумісності цієї моделі Mac."
        case .hy: return "\nBoreal-ը կարող է կառավարել օդափոխիչները միայն Mac-ի այս մոդելի համատեղելիությունը ստուգելուց հետո։"
        case .hi: return "\nइस Mac मॉडल की संगतता की पुष्टि के बाद ही Boreal पंखों को नियंत्रित कर सकता है।"
        case .zhHans: return "\n只有在验证此 Mac 机型的兼容性后，Boreal 才能控制风扇。"
        case .zhHant: return "\n只有在驗證此 Mac 機型的相容性後，Boreal 才能控制風扇。"
        case .ja: return "\nこのMacモデルとの互換性を確認した後にのみ、Borealでファンを制御できます。"
        case .ko: return "\n이 Mac 모델의 호환성을 확인한 후에만 Boreal에서 팬을 제어할 수 있습니다."
        }
    }
    var suspended: String {
        switch self {
        case .en: return "The lid is closed or your session is inactive. macOS controls the fans."
        case .ru: return "Крышка закрыта или сеанс приостановлен. Управление передано macOS."
        case .de: return "Deckel geschlossen oder Sitzung inaktiv. macOS steuert die Lüfter."
        case .es: return "Tapa cerrada o sesión inactiva. macOS controla los ventiladores."
        case .fr: return "Écran rabattu ou session inactive. macOS gère les ventilateurs."
        case .it: return "Coperchio chiuso o sessione inattiva. macOS gestisce le ventole."
        case .pl: return "Pokrywa zamknięta lub sesja nieaktywna. Wentylatorami steruje macOS."
        case .pt: return "Tampa fechada ou sessão inativa. O macOS controla as ventoinhas."
        case .tr: return "Kapak kapalı veya oturum etkin değil. Fanları macOS yönetiyor."
        case .uk: return "Кришку закрито або сеанс призупинено. Вентиляторами керує macOS."
        case .hy: return "Կափարիչը փակ է կամ աշխատաշրջանը դադարեցված է։ Կառավարում է macOS-ը։"
        case .hi: return "ढक्कन बंद है या सत्र निष्क्रिय है। पंखों को macOS नियंत्रित करता है।"
        case .zhHans: return "屏幕已合上或会话已暂停，风扇由 macOS 控制。"
        case .zhHant: return "螢幕已合上或工作階段已暫停，風扇由 macOS 控制。"
        case .ja: return "ディスプレイが閉じているか、セッションが停止中です。macOSがファンを制御しています。"
        case .ko: return "덮개가 닫혔거나 세션이 비활성 상태입니다. macOS가 팬을 제어합니다."
        }
    }
    var external: String {
        switch self {
        case .en: return "Another app is controlling the fans. Turn it off before starting Boreal."
        case .ru: return "Другой контроллер уже управляет вентиляторами. Отключите его перед запуском Boreal."
        case .de: return "Eine andere App steuert die Lüfter. Deaktiviere sie vor dem Start von Boreal."
        case .es: return "Otra app controla los ventiladores. Desactívala antes de iniciar Boreal."
        case .fr: return "Une autre app gère les ventilateurs. Désactivez-la avant de lancer Boreal."
        case .it: return "Un’altra app gestisce le ventole. Disattivala prima di avviare Boreal."
        case .pl: return "Inna aplikacja steruje wentylatorami. Wyłącz ją przed uruchomieniem Boreal."
        case .pt: return "Outra aplicação controla as ventoinhas. Desative-a antes de iniciar o Boreal."
        case .tr: return "Fanları başka bir uygulama yönetiyor. Boreal’ı başlatmadan önce o uygulamayı kapatın."
        case .uk: return "Вентиляторами керує інша програма. Вимкніть її перед запуском Boreal."
        case .hy: return "Օդափոխիչները կառավարում է այլ ծրագիր։ Անջատեք այն նախքան Boreal-ը բացելը։"
        case .hi: return "दूसरा ऐप पंखों को नियंत्रित कर रहा है। Boreal शुरू करने से पहले उसे बंद करें।"
        case .zhHans: return "其他应用正在控制风扇，请先关闭该应用再启动 Boreal。"
        case .zhHant: return "其他App正在控制風扇，請先關閉該App再啟動 Boreal。"
        case .ja: return "別のアプリがファンを制御しています。Borealの起動前にそのアプリを停止してください。"
        case .ko: return "다른 앱이 팬을 제어하고 있습니다. Boreal을 시작하기 전에 해당 앱을 끄세요."
        }
    }
    var checking: String {
        switch self {
        case .en: return "Checking the sensors and the cooling service."
        case .ru: return "Проверяем датчики и доступ к службе охлаждения."
        case .de: return "Sensoren und Kühldienst werden geprüft."
        case .es: return "Comprobando los sensores y el servicio de refrigeración."
        case .fr: return "Vérification des capteurs et du service de refroidissement."
        case .it: return "Verifica dei sensori e del servizio di raffreddamento."
        case .pl: return "Sprawdzanie czujników i usługi chłodzenia."
        case .pt: return "A verificar sensores e serviço de arrefecimento."
        case .tr: return "Sensörler ve soğutma servisi denetleniyor."
        case .uk: return "Перевіряємо датчики й доступ до служби охолодження."
        case .hy: return "Ստուգում ենք տվիչներն ու հովացման ծառայությունը։"
        case .hi: return "सेंसर और कूलिंग सेवा की जाँच हो रही है।"
        case .zhHans: return "正在检查传感器和散热服务。"
        case .zhHant: return "正在檢查感測器和散熱服務。"
        case .ja: return "センサーと冷却サービスを確認しています。"
        case .ko: return "센서와 냉각 서비스를 확인하는 중입니다."
        }
    }
    var releasing: String {
        switch self {
        case .en: return "Returning fan control to macOS."
        case .ru: return "Возвращаем управление вентиляторами в macOS."
        case .de: return "Die Lüftersteuerung geht an macOS zurück."
        case .es: return "Devolviendo el control a macOS."
        case .fr: return "Retour du contrôle des ventilateurs à macOS."
        case .it: return "Restituzione del controllo a macOS."
        case .pl: return "Przekazywanie sterowania do macOS."
        case .pt: return "A devolver o controlo ao macOS."
        case .tr: return "Fan denetimi macOS’e devrediliyor."
        case .uk: return "Повертаємо керування вентиляторами macOS."
        case .hy: return "Կառավարումը վերադարձվում է macOS-ին։"
        case .hi: return "पंखों का नियंत्रण macOS को लौटाया जा रहा है।"
        case .zhHans: return "正在将风扇控制权交还给 macOS。"
        case .zhHant: return "正在將風扇控制權交還給 macOS。"
        case .ja: return "ファンの制御をmacOSに戻しています。"
        case .ko: return "팬 제어를 macOS에 돌려주는 중입니다."
        }
    }
    var waitingSensors: String {
        switch self {
        case .en: return "Waiting for sensor readings."
        case .ru: return "Ожидаем показаний датчиков."
        case .de: return "Warten auf Messwerte."
        case .es: return "Esperando lecturas de los sensores."
        case .fr: return "En attente des mesures des capteurs."
        case .it: return "In attesa delle letture dei sensori."
        case .pl: return "Oczekiwanie na odczyty czujników."
        case .pt: return "A aguardar leituras dos sensores."
        case .tr: return "Sensör ölçümleri bekleniyor."
        case .uk: return "Чекаємо на покази датчиків."
        case .hy: return "Սպասում ենք տվիչների ցուցումներին։"
        case .hi: return "सेंसर की रीडिंग की प्रतीक्षा है।"
        case .zhHans: return "正在等待传感器读数。"
        case .zhHant: return "正在等待感測器讀數。"
        case .ja: return "センサーの測定値を待っています。"
        case .ko: return "센서 값을 기다리는 중입니다."
        }
    }
    func testing(_ seconds: Int) -> String {
        switch self {
        case .en: return "Testing fans. \(seconds) s remaining."
        case .ru: return "Проверка вентиляторов. Осталось \(seconds) с."
        case .de: return "Lüftertest. Noch \(seconds) s."
        case .es: return "Prueba de ventiladores. Quedan \(seconds) s."
        case .fr: return "Test des ventilateurs. Il reste \(seconds) s."
        case .it: return "Test delle ventole. Restano \(seconds) s."
        case .pl: return "Test wentylatorów. Pozostało \(seconds) s."
        case .pt: return "Teste das ventoinhas. Faltam \(seconds) s."
        case .tr: return "Fan testi sürüyor. Kalan süre \(seconds) sn."
        case .uk: return "Перевірка вентиляторів. Залишилося \(seconds) с."
        case .hy: return "Օդափոխիչների փորձարկում։ Մնացել է \(seconds) վ։"
        case .hi: return "पंखों का परीक्षण जारी है। \(seconds) सेकंड शेष।"
        case .zhHans: return "正在测试风扇，还剩 \(seconds) 秒。"
        case .zhHant: return "正在測試風扇，還剩 \(seconds) 秒。"
        case .ja: return "ファンをテスト中です。残り\(seconds)秒です。"
        case .ko: return "팬 테스트 중입니다. \(seconds)초 남았습니다."
        }
    }
    var checkingLoad: String {
        switch self {
        case .en: return "Checking whether the load is rising again. This takes up to 3 seconds."
        case .ru: return "Проверяем повторный рост нагрузки. Это займёт до 3 с."
        case .de: return "Boreal prüft bis zu 3 s lang, ob die Last erneut steigt."
        case .es: return "Comprobando si la carga vuelve a subir. Puede tardar hasta 3 s."
        case .fr: return "Boreal vérifie si la charge remonte. Cela prend jusqu’à 3 s."
        case .it: return "Verifica di un nuovo aumento del carico. Richiede fino a 3 s."
        case .pl: return "Sprawdzanie, czy obciążenie znów rośnie. Może to potrwać do 3 s."
        case .pt: return "A verificar se a carga volta a subir. Pode demorar até 3 s."
        case .tr: return "Yükün yeniden artıp artmadığı denetleniyor. Bu işlem en fazla 3 sn sürer."
        case .uk: return "Перевіряємо, чи не зростає навантаження знову. Це триватиме до 3 с."
        case .hy: return "Ստուգում ենք՝ արդյոք բեռը կրկին աճում է։ Սա կտևի մինչև 3 վ։"
        case .hi: return "लोड फिर बढ़ रहा है या नहीं, इसकी जाँच में 3 सेकंड तक लग सकते हैं।"
        case .zhHans: return "正在检查负载是否再次上升，最多需要 3 秒。"
        case .zhHant: return "正在檢查負載是否再次上升，最多需要 3 秒。"
        case .ja: return "負荷が再び上がっていないかを最大3秒間確認します。"
        case .ko: return "부하가 다시 증가하는지 최대 3초 동안 확인합니다."
        }
    }
    func coolingDown(_ seconds: Int) -> String {
        switch self {
        case .en: return "Cooling down. macOS will take over in \(seconds) s."
        case .ru: return "Остывание. До возврата в macOS осталось \(seconds) с."
        case .de: return "Abkühlung. macOS übernimmt in \(seconds) s."
        case .es: return "Enfriando. macOS retomará el control en \(seconds) s."
        case .fr: return "Refroidissement en cours. macOS reprendra le contrôle dans \(seconds) s."
        case .it: return "Raffreddamento. macOS riprenderà il controllo tra \(seconds) s."
        case .pl: return "Chłodzenie. macOS przejmie sterowanie za \(seconds) s."
        case .pt: return "A arrefecer. O macOS retoma o controlo em \(seconds) s."
        case .tr: return "Soğutuluyor. macOS \(seconds) sn sonra denetimi devralacak."
        case .uk: return "Охолодження. macOS відновить керування за \(seconds) с."
        case .hy: return "Հովացում։ \(seconds) վ-ից կառավարումը կվերադառնա macOS-ին։"
        case .hi: return "तापमान घट रहा है। \(seconds) सेकंड में macOS नियंत्रण लेगा।"
        case .zhHans: return "正在降温，macOS 将在 \(seconds) 秒后接管。"
        case .zhHant: return "正在降溫，macOS 將在 \(seconds) 秒後接管。"
        case .ja: return "冷却中です。\(seconds)秒後に制御をmacOSに戻します。"
        case .ko: return "냉각 중입니다. \(seconds)초 후 macOS가 다시 제어합니다."
        }
    }
    var atMax: String {
        switch self {
        case .en: return "Boreal requested full fan speed."
        case .ru: return "Boreal запросил максимальные обороты."
        case .de: return "Boreal hat die maximale Drehzahl angefordert."
        case .es: return "Boreal ha solicitado la velocidad máxima."
        case .fr: return "Boreal a demandé la vitesse maximale."
        case .it: return "Boreal ha richiesto la velocità massima."
        case .pl: return "Boreal zażądał maksymalnych obrotów."
        case .pt: return "O Boreal pediu a velocidade máxima."
        case .tr: return "Boreal en yüksek fan hızını istedi."
        case .uk: return "Boreal запитав максимальні оберти."
        case .hy: return "Boreal-ը պահանջել է առավելագույն արագություն։"
        case .hi: return "Boreal ने अधिकतम गति का अनुरोध किया है।"
        case .zhHans: return "Boreal 已请求风扇全速运转。"
        case .zhHant: return "Boreal 已請求風扇全速運轉。"
        case .ja: return "Borealが最大回転数を要求しました。"
        case .ko: return "Boreal이 최고 속도를 요청했습니다."
        }
    }
    var turnOffToRelease: String {
        switch self {
        case .en: return "Turn off auto cooling to return control to macOS."
        case .ru: return "Для возврата в macOS выключите автоохлаждение."
        case .de: return "Deaktiviere die automatische Kühlung, damit macOS wieder übernimmt."
        case .es: return "Desactiva la refrigeración automática para devolver el control a macOS."
        case .fr: return "Désactivez le refroidissement automatique pour rendre le contrôle à macOS."
        case .it: return "Disattiva il raffreddamento automatico per restituire il controllo a macOS."
        case .pl: return "Wyłącz automatyczne chłodzenie, aby przekazać sterowanie do macOS."
        case .pt: return "Desative o arrefecimento automático para devolver o controlo ao macOS."
        case .tr: return "Denetimi macOS’e devretmek için otomatik soğutmayı kapatın."
        case .uk: return "Щоб повернути керування macOS, вимкніть автоохолодження."
        case .hy: return "Կառավարումը macOS-ին վերադարձնելու համար անջատեք ինքնաշխատ հովացումը։"
        case .hi: return "macOS को नियंत्रण लौटाने के लिए ऑटो कूलिंग बंद करें।"
        case .zhHans: return "关闭自动散热即可将控制权交还给 macOS。"
        case .zhHant: return "關閉自動散熱即可將控制權交還給 macOS。"
        case .ja: return "制御をmacOSに戻すには、自動冷却をオフにしてください。"
        case .ko: return "macOS에 제어를 돌려주려면 자동 냉각을 끄세요."
        }
    }
    var adjusting: String {
        switch self {
        case .en: return "Boreal adjusts fan speed based on CPU and GPU temperatures."
        case .ru: return "Boreal регулирует обороты по температуре CPU и GPU."
        case .de: return "Boreal regelt die Drehzahl anhand der CPU- und GPU-Temperatur."
        case .es: return "Boreal regula la velocidad según las temperaturas de la CPU y la GPU."
        case .fr: return "Boreal adapte la vitesse aux températures du CPU et du GPU."
        case .it: return "Boreal regola la velocità in base alle temperature di CPU e GPU."
        case .pl: return "Boreal reguluje obroty na podstawie temperatur CPU i GPU."
        case .pt: return "O Boreal regula a velocidade com base nas temperaturas da CPU e da GPU."
        case .tr: return "Boreal fan hızını CPU ve GPU sıcaklıklarına göre ayarlıyor."
        case .uk: return "Boreal регулює оберти за температурою процесора й графіки."
        case .hy: return "Boreal-ը կարգավորում է արագությունն ըստ CPU-ի և GPU-ի ջերմաստիճանների։"
        case .hi: return "Boreal CPU और GPU के तापमान के अनुसार पंखों की गति बदलता है।"
        case .zhHans: return "Boreal 根据 CPU 和 GPU 温度调节转速。"
        case .zhHant: return "Boreal 根據 CPU 和 GPU 溫度調節轉速。"
        case .ja: return "BorealがCPUとGPUの温度に応じて回転数を調整します。"
        case .ko: return "Boreal이 CPU와 GPU 온도에 따라 팬 속도를 조절합니다."
        }
    }
    var watching: String {
        switch self {
        case .en: return "Boreal is monitoring temperatures. macOS still controls the fans."
        case .ru: return "Boreal следит за нагревом. Вентиляторами пока управляет macOS."
        case .de: return "Boreal überwacht die Temperaturen. macOS steuert noch die Lüfter."
        case .es: return "Boreal vigila las temperaturas. macOS aún controla los ventiladores."
        case .fr: return "Boreal surveille les températures. macOS gère encore les ventilateurs."
        case .it: return "Boreal monitora le temperature. macOS gestisce ancora le ventole."
        case .pl: return "Boreal śledzi temperatury. Wentylatorami nadal steruje macOS."
        case .pt: return "O Boreal monitoriza as temperaturas. O macOS ainda controla as ventoinhas."
        case .tr: return "Boreal sıcaklıkları izliyor. Fanları hâlâ macOS yönetiyor."
        case .uk: return "Boreal стежить за температурою. Вентиляторами поки керує macOS."
        case .hy: return "Boreal-ը հետևում է ջերմաստիճանին։ Դեռ կառավարում է macOS-ը։"
        case .hi: return "Boreal तापमान देख रहा है। नियंत्रण अभी macOS के पास है।"
        case .zhHans: return "Boreal 正在监测温度，风扇仍由 macOS 控制。"
        case .zhHant: return "Boreal 正在監測溫度，風扇仍由 macOS 控制。"
        case .ja: return "Borealが温度を監視しています。現在はmacOSがファンを制御しています。"
        case .ko: return "Boreal이 온도를 확인하고 있습니다. 아직 macOS가 팬을 제어합니다."
        }
    }
    var observing: String {
        switch self {
        case .en: return "Boreal is monitoring your Mac. macOS controls the fans."
        case .ru: return "Boreal показывает данные. Охлаждением управляет macOS."
        case .de: return "Boreal zeigt die Messwerte an. macOS steuert die Lüfter."
        case .es: return "Boreal muestra los datos. macOS controla los ventiladores."
        case .fr: return "Boreal affiche les mesures. macOS gère les ventilateurs."
        case .it: return "Boreal mostra i dati. macOS gestisce le ventole."
        case .pl: return "Boreal wyświetla odczyty. Wentylatorami steruje macOS."
        case .pt: return "O Boreal mostra os dados. O macOS controla as ventoinhas."
        case .tr: return "Boreal verileri gösteriyor. Fanları macOS yönetiyor."
        case .uk: return "Boreal показує дані. Вентиляторами керує macOS."
        case .hy: return "Boreal-ը ցույց է տալիս տվյալները։ Օդափոխիչները կառավարում է macOS-ը։"
        case .hi: return "Boreal डेटा दिखा रहा है। पंखों को macOS नियंत्रित करता है।"
        case .zhHans: return "Boreal 显示监测数据，风扇由 macOS 控制。"
        case .zhHant: return "Boreal 顯示監測資料，風扇由 macOS 控制。"
        case .ja: return "Borealは測定値を表示し、macOSがファンを制御しています。"
        case .ko: return "Boreal은 측정값을 표시하고 macOS가 팬을 제어합니다."
        }
    }
    var statusDetails: String {
        switch self {
        case .en: return "Show cooling status details"
        case .ru: return "Подробнее о состоянии охлаждения"
        case .de: return "Details zur Kühlung"
        case .es: return "Detalles de la refrigeración"
        case .fr: return "Détails du refroidissement"
        case .it: return "Dettagli del raffreddamento"
        case .pl: return "Szczegóły chłodzenia"
        case .pt: return "Detalhes do arrefecimento"
        case .tr: return "Soğutma durumu ayrıntıları"
        case .uk: return "Докладніше про стан охолодження"
        case .hy: return "Հովացման մանրամասներ"
        case .hi: return "कूलिंग की स्थिति का विवरण"
        case .zhHans: return "查看散热状态详情"
        case .zhHant: return "查看散熱狀態詳情"
        case .ja: return "冷却状態の詳細を表示"
        case .ko: return "냉각 상태 세부 정보"
        }
    }
    var appSettings: String {
        switch self {
        case .en: return "Boreal settings"
        case .ru: return "Настройки Boreal"
        case .de: return "Boreal-Einstellungen"
        case .es: return "Ajustes de Boreal"
        case .fr: return "Réglages de Boreal"
        case .it: return "Impostazioni di Boreal"
        case .pl: return "Ustawienia Boreal"
        case .pt: return "Definições do Boreal"
        case .tr: return "Boreal ayarları"
        case .uk: return "Параметри Boreal"
        case .hy: return "Boreal-ի կարգավորումներ"
        case .hi: return "Boreal सेटिंग्ज़"
        case .zhHans: return "Boreal 设置"
        case .zhHant: return "Boreal 設定"
        case .ja: return "Borealの設定"
        case .ko: return "Boreal 설정"
        }
    }
    var stop: String {
        switch self {
        case .en: return "Stop"
        case .ru: return "Стоп"
        case .de: return "Stopp"
        case .es: return "Parar"
        case .fr: return "Arrêter"
        case .it: return "Stop"
        case .pl: return "Stop"
        case .pt: return "Parar"
        case .tr: return "Durdur"
        case .uk: return "Стоп"
        case .hy: return "Կանգ"
        case .hi: return "रोकें"
        case .zhHans: return "停止"
        case .zhHant: return "停止"
        case .ja: return "停止"
        case .ko: return "중지"
        }
    }
    var tenSecondTest: String {
        switch self {
        case .en: return "Test 10 s"
        case .ru: return "Тест 10 с"
        case .de: return "Test 10 s"
        case .es: return "Prueba 10 s"
        case .fr: return "Test 10 s"
        case .it: return "Test 10 s"
        case .pl: return "Test 10 s"
        case .pt: return "Teste 10 s"
        case .tr: return "10 sn test"
        case .uk: return "Тест 10 с"
        case .hy: return "Փորձ՝ 10 վ"
        case .hi: return "10 सेकंड का परीक्षण"
        case .zhHans: return "测试 10 秒"
        case .zhHant: return "測試 10 秒"
        case .ja: return "10秒テスト"
        case .ko: return "10초 테스트"
        }
    }
    var stopTest: String {
        switch self {
        case .en: return "Stop the fan test only"
        case .ru: return "Завершить только тест вентиляторов"
        case .de: return "Nur den Lüftertest beenden"
        case .es: return "Detener solo la prueba"
        case .fr: return "Arrêter uniquement le test"
        case .it: return "Termina solo il test delle ventole"
        case .pl: return "Zakończ tylko test wentylatorów"
        case .pt: return "Terminar apenas o teste"
        case .tr: return "Yalnızca fan testini bitir"
        case .uk: return "Завершити лише тест вентиляторів"
        case .hy: return "Ավարտել միայն փորձարկումը"
        case .hi: return "केवल पंखों का परीक्षण रोकें"
        case .zhHans: return "仅结束风扇测试"
        case .zhHant: return "僅結束風扇測試"
        case .ja: return "ファンテストのみ終了"
        case .ko: return "팬 테스트만 종료"
        }
    }
    var startTest: String {
        switch self {
        case .en: return "Check that both fans speed up during a 10-second test"
        case .ru: return "Проверить разгон обоих вентиляторов за 10 секунд"
        case .de: return "Drehzahlanstieg beider Lüfter 10 Sekunden lang prüfen"
        case .es: return "Comprobar la aceleración de ambos ventiladores durante 10 segundos"
        case .fr: return "Vérifier l’accélération des deux ventilateurs pendant 10 secondes"
        case .it: return "Verifica l’accelerazione di entrambe le ventole per 10 secondi"
        case .pl: return "Sprawdź wzrost obrotów obu wentylatorów w ciągu 10 sekund"
        case .pt: return "Verificar a aceleração das duas ventoinhas durante 10 segundos"
        case .tr: return "Her iki fanın da hızlandığını 10 saniye boyunca denetle"
        case .uk: return "Перевірити розгін обох вентиляторів за 10 секунд"
        case .hy: return "10 վայրկյանում ստուգել երկու օդափոխիչների արագացումը"
        case .hi: return "10 सेकंड तक जाँचें कि दोनों पंखों की गति बढ़ती है या नहीं"
        case .zhHans: return "用 10 秒检查两个风扇是否加速"
        case .zhHant: return "用 10 秒檢查兩個風扇是否加速"
        case .ja: return "両方のファンの回転数が上がるか10秒間確認します"
        case .ko: return "10초 동안 두 팬의 속도가 증가하는지 확인"
        }
    }
    var testRequirements: String {
        switch self {
        case .en: return "Testing requires sensor readings and macOS fan control."
        case .ru: return "Тест доступен, когда оборотами управляет macOS и есть показания датчиков."
        case .de: return "Der Test erfordert Sensordaten und Lüftersteuerung durch macOS."
        case .es: return "La prueba requiere lecturas de los sensores y que macOS controle los ventiladores."
        case .fr: return "Le test nécessite les mesures des capteurs et le contrôle des ventilateurs par macOS."
        case .it: return "Il test richiede letture dei sensori e il controllo delle ventole da parte di macOS."
        case .pl: return "Test wymaga odczytów czujników i sterowania wentylatorami przez macOS."
        case .pt: return "O teste requer leituras dos sensores e controlo das ventoinhas pelo macOS."
        case .tr: return "Test için sensör verileri gereklidir ve fanları macOS yönetmelidir."
        case .uk: return "Для тесту потрібні покази датчиків і керування вентиляторами з боку macOS."
        case .hy: return "Փորձարկման համար անհրաժեշտ են տվիչների ցուցումները և օդափոխիչների կառավարումը macOS-ի կողմից։"
        case .hi: return "परीक्षण के लिए सेंसर का डेटा उपलब्ध होना चाहिए और नियंत्रण macOS के पास होना चाहिए।"
        case .zhHans: return "只有在可读取传感器数据且风扇由 macOS 控制时才能测试。"
        case .zhHant: return "只有在可讀取感測器資料且風扇由 macOS 控制時才能測試。"
        case .ja: return "テストにはセンサーの測定値が必要です。macOSがファンを制御しているときに実行できます。"
        case .ko: return "센서 값이 있고 macOS가 팬을 제어할 때만 테스트할 수 있습니다."
        }
    }
}

// Metrics and cooling
extension Strings {
    var cpu: String {
        switch self {
        case .en: return "CPU"
        case .ru: return "Процессор"
        case .de: return "CPU"
        case .es: return "CPU"
        case .fr: return "CPU"
        case .it: return "CPU"
        case .pl: return "CPU"
        case .pt: return "CPU"
        case .tr: return "CPU"
        case .uk: return "Процесор"
        case .hy: return "CPU"
        case .hi: return "CPU"
        case .zhHans: return "CPU"
        case .zhHant: return "CPU"
        case .ja: return "CPU"
        case .ko: return "CPU"
        }
    }
    var gpu: String {
        switch self {
        case .en: return "GPU"
        case .ru: return "Графика"
        case .de: return "GPU"
        case .es: return "GPU"
        case .fr: return "GPU"
        case .it: return "GPU"
        case .pl: return "GPU"
        case .pt: return "GPU"
        case .tr: return "GPU"
        case .uk: return "Графіка"
        case .hy: return "GPU"
        case .hi: return "GPU"
        case .zhHans: return "GPU"
        case .zhHant: return "GPU"
        case .ja: return "GPU"
        case .ko: return "GPU"
        }
    }
    var cpuLoad: String {
        switch self {
        case .en: return "CPU load"
        case .ru: return "Загрузка CPU"
        case .de: return "CPU-Last"
        case .es: return "Carga de CPU"
        case .fr: return "Charge CPU"
        case .it: return "Carico CPU"
        case .pl: return "Obciążenie CPU"
        case .pt: return "Carga da CPU"
        case .tr: return "CPU yükü"
        case .uk: return "Навантаження CPU"
        case .hy: return "CPU-ի բեռ"
        case .hi: return "CPU लोड"
        case .zhHans: return "CPU 负载"
        case .zhHant: return "CPU 負載"
        case .ja: return "CPU負荷"
        case .ko: return "CPU 부하"
        }
    }
    var socPower: String {
        switch self {
        case .en: return "SoC power"
        case .ru: return "Мощность SoC"
        case .de: return "SoC-Leistung"
        case .es: return "Potencia SoC"
        case .fr: return "Puissance SoC"
        case .it: return "Potenza SoC"
        case .pl: return "Moc SoC"
        case .pt: return "Potência SoC"
        case .tr: return "SoC gücü"
        case .uk: return "Потужність SoC"
        case .hy: return "SoC հզորություն"
        case .hi: return "SoC पावर"
        case .zhHans: return "SoC 功耗"
        case .zhHant: return "SoC 功耗"
        case .ja: return "SoC電力"
        case .ko: return "SoC 전력"
        }
    }
    var watt: String {
        switch self {
        case .en: return "W"
        case .ru: return "Вт"
        case .de: return "W"
        case .es: return "W"
        case .fr: return "W"
        case .it: return "W"
        case .pl: return "W"
        case .pt: return "W"
        case .tr: return "W"
        case .uk: return "Вт"
        case .hy: return "Վտ"
        case .hi: return "W"
        case .zhHans: return "W"
        case .zhHant: return "W"
        case .ja: return "W"
        case .ko: return "W"
        }
    }
    var powerDetail: String {
        switch self {
        case .en: return "Current estimated chip power from the PHPC sensor."
        case .ru: return "Текущая оценка тепловой мощности чипа по датчику PHPC."
        case .de: return "Geschätzte aktuelle Chipleistung laut PHPC-Sensor."
        case .es: return "Potencia actual del chip estimada por el sensor PHPC."
        case .fr: return "Estimation de la puissance actuelle de la puce par le capteur PHPC."
        case .it: return "Stima della potenza attuale del chip dal sensore PHPC."
        case .pl: return "Szacowana bieżąca moc układu według czujnika PHPC."
        case .pt: return "Estimativa da potência atual do chip pelo sensor PHPC."
        case .tr: return "PHPC sensörüne göre çipin tahmini anlık gücü."
        case .uk: return "Оцінка поточної потужності чипа за даними датчика PHPC."
        case .hy: return "Չիպի ընթացիկ հզորության գնահատականն ըստ PHPC տվիչի։"
        case .hi: return "PHPC सेंसर से चिप की मौजूदा पावर का अनुमान।"
        case .zhHans: return "根据 PHPC 传感器估算的芯片当前功耗。"
        case .zhHant: return "根據 PHPC 感測器估算的晶片目前功耗。"
        case .ja: return "PHPCセンサーによる現在のチップ消費電力の推定値。"
        case .ko: return "PHPC 센서로 추정한 현재 칩 소비 전력입니다."
        }
    }
    var lastReturn: String {
        switch self {
        case .en: return "Last handoff to macOS"
        case .ru: return "Последний возврат в macOS"
        case .de: return "Letzte Rückgabe an macOS"
        case .es: return "Último retorno a macOS"
        case .fr: return "Dernier retour à macOS"
        case .it: return "Ultimo ritorno a macOS"
        case .pl: return "Ostatni powrót do macOS"
        case .pt: return "Último retorno ao macOS"
        case .tr: return "macOS’e son devir"
        case .uk: return "Останнє повернення до macOS"
        case .hy: return "Վերջին վերադարձը macOS-ին"
        case .hi: return "पिछली बार macOS को नियंत्रण वापसी"
        case .zhHans: return "上次交还给 macOS"
        case .zhHant: return "上次交還給 macOS"
        case .ja: return "前回macOSに制御を戻した時点"
        case .ko: return "최근 macOS 제어 복귀"
        }
    }
    var thermal: String {
        switch self {
        case .en: return "Thermal state"
        case .ru: return "Нагрев"
        case .de: return "Wärmezustand"
        case .es: return "Estado térmico"
        case .fr: return "État thermique"
        case .it: return "Stato termico"
        case .pl: return "Stan termiczny"
        case .pt: return "Estado térmico"
        case .tr: return "Isıl durum"
        case .uk: return "Нагрівання"
        case .hy: return "Տաքացում"
        case .hi: return "ताप की स्थिति"
        case .zhHans: return "温度状态"
        case .zhHant: return "溫度狀態"
        case .ja: return "温度状態"
        case .ko: return "발열 상태"
        }
    }
    var thermalHint: String {
        switch self {
        case .en: return "macOS reports the thermal state. CPU load includes all cores."
        case .ru: return "Общая оценка нагрева по данным macOS. Загрузка CPU рассчитывается по всем ядрам."
        case .de: return "macOS bewertet die Wärmeentwicklung. Die CPU-Last umfasst alle Kerne."
        case .es: return "Estado térmico indicado por macOS. La carga de CPU abarca todos los núcleos."
        case .fr: return "État thermique indiqué par macOS. La charge CPU inclut tous les cœurs."
        case .it: return "Stato termico indicato da macOS. Il carico CPU include tutti i core."
        case .pl: return "Stan termiczny według macOS. Obciążenie CPU obejmuje wszystkie rdzenie."
        case .pt: return "Estado térmico indicado pelo macOS. A carga da CPU inclui todos os núcleos."
        case .tr: return "Isıl durumu macOS bildirir. CPU yükü tüm çekirdekleri kapsar."
        case .uk: return "Оцінка нагрівання за даними macOS. Завантаження CPU враховує всі ядра."
        case .hy: return "Ջերմային վիճակն ըստ macOS-ի։ CPU-ի բեռը ներառում է բոլոր միջուկները։"
        case .hi: return "ताप की स्थिति macOS बताता है। CPU लोड में सभी कोर शामिल हैं।"
        case .zhHans: return "温度状态由 macOS 提供。CPU 负载包含所有核心。"
        case .zhHant: return "溫度狀態由 macOS 提供。CPU 負載包含所有核心。"
        case .ja: return "macOSによる温度評価です。CPU負荷は全コアを対象とします。"
        case .ko: return "macOS가 보고한 발열 상태입니다. CPU 부하는 모든 코어를 포함합니다."
        }
    }
    var early: String {
        switch self {
        case .en: return "Early start"
        case .ru: return "Ранний разгон"
        case .de: return "Frühstart"
        case .es: return "Inicio anticipado"
        case .fr: return "Départ anticipé"
        case .it: return "Avvio anticipato"
        case .pl: return "Wcześniejszy start"
        case .pt: return "Início antecipado"
        case .tr: return "Erken başlatma"
        case .uk: return "Ранній розгін"
        case .hy: return "Վաղ մեկնարկ"
        case .hi: return "जल्दी शुरुआत"
        case .zhHans: return "提前启动"
        case .zhHant: return "提前啟動"
        case .ja: return "早めに開始"
        case .ko: return "조기 시작"
        }
    }
    var stabilization: String {
        switch self {
        case .en: return "Stabilization"
        case .ru: return "Стабилизация"
        case .de: return "Stabilisierung"
        case .es: return "Estabilización"
        case .fr: return "Stabilisation"
        case .it: return "Stabilizzazione"
        case .pl: return "Stabilizacja"
        case .pt: return "Estabilização"
        case .tr: return "Dengeleme"
        case .uk: return "Стабілізація"
        case .hy: return "Կայունացում"
        case .hi: return "स्थिरीकरण"
        case .zhHans: return "稳定调节"
        case .zhHant: return "穩定調節"
        case .ja: return "安定化"
        case .ko: return "안정화"
        }
    }
    var smooth: String {
        switch self {
        case .en: return "Gradual"
        case .ru: return "Плавно"
        case .de: return "Sanft"
        case .es: return "Gradual"
        case .fr: return "Progressif"
        case .it: return "Graduale"
        case .pl: return "Płynnie"
        case .pt: return "Gradual"
        case .tr: return "Kademeli"
        case .uk: return "Плавно"
        case .hy: return "Սահուն"
        case .hi: return "धीरे-धीरे"
        case .zhHans: return "平滑加速"
        case .zhHant: return "平滑加速"
        case .ja: return "段階的"
        case .ko: return "점진적"
        }
    }
    var instant: String {
        switch self {
        case .en: return "Full speed"
        case .ru: return "Сразу максимум"
        case .de: return "Sofort Maximum"
        case .es: return "Máxima inmediata"
        case .fr: return "Maximum immédiat"
        case .it: return "Subito al massimo"
        case .pl: return "Od razu maksimum"
        case .pt: return "Máximo imediato"
        case .tr: return "Anında tam hız"
        case .uk: return "Одразу максимум"
        case .hy: return "Անմիջապես 100%"
        case .hi: return "तुरंत पूरी गति"
        case .zhHans: return "立即全速"
        case .zhHant: return "立即全速"
        case .ja: return "即座に最大"
        case .ko: return "즉시 최고 속도"
        }
    }
    var monitorOnly: String {
        switch self {
        case .en: return "Monitoring only. macOS controls the fans."
        case .ru: return "Только мониторинг. Охлаждением управляет macOS."
        case .de: return "Nur Überwachung. macOS steuert die Lüfter."
        case .es: return "Solo supervisión. macOS controla los ventiladores."
        case .fr: return "Suivi seul. macOS gère les ventilateurs."
        case .it: return "Solo monitoraggio. macOS gestisce le ventole."
        case .pl: return "Tylko monitorowanie. Wentylatorami steruje macOS."
        case .pt: return "Só monitorização. O macOS controla as ventoinhas."
        case .tr: return "Yalnızca izleme. Fanları macOS yönetiyor."
        case .uk: return "Лише моніторинг. Охолодженням керує macOS."
        case .hy: return "Միայն դիտարկում։ Կառավարում է macOS-ը։"
        case .hi: return "केवल निगरानी। नियंत्रण macOS के पास है।"
        case .zhHans: return "仅监测，风扇由 macOS 控制。"
        case .zhHant: return "僅監測，風扇由 macOS 控制。"
        case .ja: return "監視のみ。macOSがファンを制御しています。"
        case .ko: return "모니터링 전용입니다. macOS가 팬을 제어합니다."
        }
    }
    var noPower: String {
        switch self {
        case .en: return "Power unavailable. Cooling starts based on temperature."
        case .ru: return "Нет данных о мощности. Старт по температуре."
        case .de: return "Keine Leistungsdaten. Start nach Temperatur."
        case .es: return "Sin datos de potencia. Inicio según la temperatura."
        case .fr: return "Puissance indisponible. Démarrage selon la température."
        case .it: return "Potenza non disponibile. Avvio in base alla temperatura."
        case .pl: return "Brak danych o mocy. Start według temperatury."
        case .pt: return "Sem dados de potência. Início pela temperatura."
        case .tr: return "Güç verisi yok. Başlangıcı sıcaklık belirler."
        case .uk: return "Немає даних про потужність. Пуск за температурою."
        case .hy: return "Հզորության տվյալներ չկան։ Մեկնարկն ըստ ջերմաստիճանի է։"
        case .hi: return "पावर डेटा नहीं है। शुरुआत तापमान के अनुसार होगी।"
        case .zhHans: return "无功耗数据，将根据温度启动。"
        case .zhHant: return "無功耗資料，將根據溫度啟動。"
        case .ja: return "電力データがないため、温度に基づいて開始します。"
        case .ko: return "전력 데이터가 없어 온도에 따라 시작합니다."
        }
    }
    func earlyStart(_ temperature: Int) -> String {
        switch self {
        case .en: return "Cooling starts at \(temperature) °C after 3 s at 35 W or more."
        case .ru: return "При нагрузке от 35 Вт в течение 3 с старт с \(temperature) °C."
        case .de: return "Ab 35 W für 3 s beginnt die Kühlung bei \(temperature) °C."
        case .es: return "Inicio a \(temperature) °C tras 3 s a 35 W o más."
        case .fr: return "Dès \(temperature) °C après 3 s à 35 W ou plus."
        case .it: return "Avvio a \(temperature) °C dopo 3 s ad almeno 35 W."
        case .pl: return "Start przy \(temperature) °C po 3 s z mocą co najmniej 35 W."
        case .pt: return "Início a \(temperature) °C após 3 s com 35 W ou mais."
        case .tr: return "Güç 3 sn boyunca en az 35 W ise \(temperature) °C’de başlar."
        case .uk: return "За потужності від 35 Вт протягом 3 с пуск із \(temperature) °C."
        case .hy: return "Եթե հզորությունը 3 վ առնվազն 35 Վտ է, մեկնարկը՝ \(temperature) °C-ից։"
        case .hi: return "3 सेकंड तक कम से कम 35 W रहने पर \(temperature) °C से शुरुआत।"
        case .zhHans: return "功耗达到 35 W 并持续 3 秒后，从 \(temperature) °C 开始散热。"
        case .zhHant: return "功耗達到 35 W 並持續 3 秒後，從 \(temperature) °C 開始散熱。"
        case .ja: return "35 W以上が3秒続くと、\(temperature) °Cから冷却を開始します。"
        case .ko: return "35 W 이상이 3초간 유지되면 \(temperature) °C부터 냉각합니다."
        }
    }
    func fullStart(_ temperature: Int) -> String {
        switch self {
        case .en: return "Fans go to full speed at \(temperature) °C."
        case .ru: return "При \(temperature) °C сразу максимальные обороты."
        case .de: return "Volle Drehzahl ab \(temperature) °C."
        case .es: return "Velocidad máxima a \(temperature) °C."
        case .fr: return "Vitesse maximale dès \(temperature) °C."
        case .it: return "Velocità massima a \(temperature) °C."
        case .pl: return "Maksymalne obroty przy \(temperature) °C."
        case .pt: return "Velocidade máxima a \(temperature) °C."
        case .tr: return "\(temperature) °C’de hemen tam hıza geçer."
        case .uk: return "За \(temperature) °C одразу максимальні оберти."
        case .hy: return "\(temperature) °C-ում անմիջապես առավելագույն արագություն։"
        case .hi: return "\(temperature) °C पर तुरंत पूरी गति।"
        case .zhHans: return "达到 \(temperature) °C 时立即全速运转。"
        case .zhHant: return "達到 \(temperature) °C 時立即全速運轉。"
        case .ja: return "\(temperature) °Cで直ちに最大回転数にします。"
        case .ko: return "\(temperature) °C에서 즉시 최고 속도로 작동합니다."
        }
    }
    func normalStart(_ temperature: Int) -> String {
        switch self {
        case .en: return "Cooling starts when the CPU or GPU reaches \(temperature) °C."
        case .ru: return "Старт с \(temperature) °C при нагреве процессора или графики."
        case .de: return "Start bei \(temperature) °C an CPU oder GPU."
        case .es: return "Inicio al alcanzar \(temperature) °C en la CPU o la GPU."
        case .fr: return "Démarrage à \(temperature) °C sur le CPU ou le GPU."
        case .it: return "Avvio quando CPU o GPU raggiunge \(temperature) °C."
        case .pl: return "Start, gdy CPU lub GPU osiągnie \(temperature) °C."
        case .pt: return "Início quando a CPU ou a GPU atinge \(temperature) °C."
        case .tr: return "CPU veya GPU \(temperature) °C’ye ulaştığında başlar."
        case .uk: return "Пуск, коли процесор або графіка досягає \(temperature) °C."
        case .hy: return "Մեկնարկ, երբ CPU-ն կամ GPU-ն հասնում է \(temperature) °C-ի։"
        case .hi: return "CPU या GPU का तापमान \(temperature) °C होने पर शुरुआत।"
        case .zhHans: return "CPU 或 GPU 达到 \(temperature) °C 时启动。"
        case .zhHant: return "CPU 或 GPU 達到 \(temperature) °C 時啟動。"
        case .ja: return "CPUまたはGPUが\(temperature) °Cに達すると開始します。"
        case .ko: return "CPU 또는 GPU가 \(temperature) °C에 도달하면 시작합니다."
        }
    }
}

// Controls
extension Strings {
    var autoCooling: String {
        switch self {
        case .en: return "Auto cooling"
        case .ru: return "Автоохлаждение"
        case .de: return "Automatische Kühlung"
        case .es: return "Refrigeración automática"
        case .fr: return "Refroidissement automatique"
        case .it: return "Raffreddamento automatico"
        case .pl: return "Automatyczne chłodzenie"
        case .pt: return "Arrefecimento automático"
        case .tr: return "Otomatik soğutma"
        case .uk: return "Автоохолодження"
        case .hy: return "Ինքնաշխատ հովացում"
        case .hi: return "ऑटो कूलिंग"
        case .zhHans: return "自动散热"
        case .zhHant: return "自動散熱"
        case .ja: return "自動冷却"
        case .ko: return "자동 냉각"
        }
    }
    var autoHint: String {
        switch self {
        case .en: return "Turn this off to return fan control to macOS. Monitoring continues."
        case .ru: return "Если выключить, обороты регулирует macOS. Мониторинг продолжится."
        case .de: return "Beim Ausschalten übernimmt macOS die Lüfter. Die Überwachung läuft weiter."
        case .es: return "Al desactivarla, macOS retoma el control. La supervisión continúa."
        case .fr: return "Désactivez cette option pour rendre le contrôle à macOS. Le suivi continue."
        case .it: return "Se disattivato, macOS riprende il controllo. Il monitoraggio continua."
        case .pl: return "Po wyłączeniu sterowanie przejmie macOS. Monitorowanie będzie kontynuowane."
        case .pt: return "Se desativar esta opção, o macOS retoma o controlo. A monitorização continua."
        case .tr: return "Kapatıldığında fanları macOS yönetir. İzleme sürer."
        case .uk: return "Якщо вимкнути, обертами керуватиме macOS. Моніторинг триватиме."
        case .hy: return "Անջատելիս կառավարումը կվերադառնա macOS-ին։ Դիտարկումը կշարունակվի։"
        case .hi: return "बंद करने पर macOS नियंत्रण लेगा। निगरानी जारी रहेगी।"
        case .zhHans: return "关闭后由 macOS 控制风扇，监测仍会继续。"
        case .zhHant: return "關閉後由 macOS 控制風扇，監測仍會繼續。"
        case .ja: return "オフにすると制御がmacOSに戻ります。監視は続きます。"
        case .ko: return "끄면 macOS가 팬을 제어합니다. 모니터링은 계속됩니다."
        }
    }
    var threshold: String {
        switch self {
        case .en: return "Main threshold"
        case .ru: return "Основной порог"
        case .de: return "Startschwelle"
        case .es: return "Umbral principal"
        case .fr: return "Seuil principal"
        case .it: return "Soglia principale"
        case .pl: return "Główny próg"
        case .pt: return "Limite principal"
        case .tr: return "Ana eşik"
        case .uk: return "Основний поріг"
        case .hy: return "Հիմնական շեմ"
        case .hi: return "मुख्य सीमा"
        case .zhHans: return "主要阈值"
        case .zhHant: return "主要臨界值"
        case .ja: return "開始温度"
        case .ko: return "시작 온도"
        }
    }
    var thresholdHint: String {
        switch self {
        case .en: return "Boreal uses the higher CPU or GPU temperature and keeps the gap between thresholds."
        case .ru: return "Учитывается большая из температур CPU и GPU. Разница между порогами сохраняется."
        case .de: return "Der höhere Wert von CPU und GPU zählt. Der Abstand der Schwellen bleibt gleich."
        case .es: return "Se usa la mayor temperatura entre CPU y GPU. Se mantiene la diferencia entre umbrales."
        case .fr: return "La température la plus élevée du CPU ou du GPU est retenue. L’écart entre les seuils est conservé."
        case .it: return "Conta la temperatura più alta tra CPU e GPU. La differenza tra le soglie resta invariata."
        case .pl: return "Liczy się wyższa z temperatur CPU i GPU. Różnica między progami pozostaje stała."
        case .pt: return "É usada a temperatura mais alta entre CPU e GPU. A diferença entre os limites mantém-se."
        case .tr: return "CPU ve GPU sıcaklıklarından yüksek olanı kullanılır. Eşikler arasındaki fark korunur."
        case .uk: return "Враховується вища з температур CPU і GPU. Різниця між порогами зберігається."
        case .hy: return "Հաշվի է առնվում CPU-ի և GPU-ի ջերմաստիճաններից բարձրը։ Շեմերի տարբերությունը պահպանվում է։"
        case .hi: return "CPU और GPU में से अधिक तापमान का उपयोग होता है। दोनों सीमाओं का अंतर बना रहता है।"
        case .zhHans: return "以 CPU 和 GPU 中的较高温度为准。调整时保持两个阈值的温差。"
        case .zhHant: return "以 CPU 和 GPU 中的較高溫度為準。調整時保持兩個臨界值的溫差。"
        case .ja: return "CPUとGPUの高い方の温度を使用します。2つのしきい値の差は維持されます。"
        case .ko: return "CPU와 GPU 중 더 높은 온도를 사용합니다. 두 기준 온도의 차이는 유지됩니다."
        }
    }
    var curve: String {
        switch self {
        case .en: return "Fan curve"
        case .ru: return "Кривая оборотов"
        case .de: return "Lüfterkurve"
        case .es: return "Curva de velocidad"
        case .fr: return "Courbe de vitesse"
        case .it: return "Curva ventole"
        case .pl: return "Krzywa obrotów"
        case .pt: return "Curva de velocidade"
        case .tr: return "Fan eğrisi"
        case .uk: return "Крива обертів"
        case .hy: return "Արագության կոր"
        case .hi: return "पंखों का वक्र"
        case .zhHans: return "风扇曲线"
        case .zhHant: return "風扇曲線"
        case .ja: return "ファンカーブ"
        case .ko: return "팬 곡선"
        }
    }
    var curveHint: String {
        switch self {
        case .en: return "Adjust fan speed, ramp rate and stabilization"
        case .ru: return "Настроить обороты, темп разгона и стабилизацию"
        case .de: return "Drehzahl, Anstieg und Stabilisierung einstellen"
        case .es: return "Ajustar velocidad, aceleración y estabilización"
        case .fr: return "Régler la vitesse, l’accélération et la stabilisation"
        case .it: return "Regola velocità, accelerazione e stabilizzazione"
        case .pl: return "Ustaw obroty, tempo wzrostu i stabilizację"
        case .pt: return "Ajustar velocidade, aceleração e estabilização"
        case .tr: return "Hızı, hızlanmayı ve dengelemeyi ayarla"
        case .uk: return "Налаштувати оберти, темп розгону й стабілізацію"
        case .hy: return "Կարգավորել արագությունը, արագացումն ու կայունացումը"
        case .hi: return "गति, उसकी वृद्धि दर और स्थिरीकरण तय करें"
        case .zhHans: return "调节转速、加速速率和稳定模式"
        case .zhHant: return "調節轉速、加速速率和穩定模式"
        case .ja: return "回転数、加速の速さ、安定化を調整"
        case .ko: return "속도, 가속 및 안정화 설정"
        }
    }
    var handoff: String {
        switch self {
        case .en: return "Return to macOS"
        case .ru: return "Возврат в macOS"
        case .de: return "Zurück zu macOS"
        case .es: return "Volver a macOS"
        case .fr: return "Retour à macOS"
        case .it: return "Ritorno a macOS"
        case .pl: return "Powrót do macOS"
        case .pt: return "Voltar ao macOS"
        case .tr: return "macOS’e dönüş"
        case .uk: return "Назад до macOS"
        case .hy: return "Վերադարձ macOS-ին"
        case .hi: return "macOS को वापसी"
        case .zhHans: return "交还给 macOS"
        case .zhHant: return "交還給 macOS"
        case .ja: return "macOSに戻す"
        case .ko: return "macOS로 복귀"
        }
    }
    var untilOff: String {
        switch self {
        case .en: return "Manual handoff"
        case .ru: return "До отключения"
        case .de: return "Bis zum Ausschalten"
        case .es: return "Hasta desactivar"
        case .fr: return "Jusqu’à l’arrêt"
        case .it: return "Fino alla disattivazione"
        case .pl: return "Do wyłączenia"
        case .pt: return "Até desativar"
        case .tr: return "Kapatılana kadar"
        case .uk: return "До вимкнення"
        case .hy: return "Մինչև անջատելը"
        case .hi: return "बंद करने तक"
        case .zhHans: return "直到手动关闭"
        case .zhHant: return "直到手動關閉"
        case .ja: return "オフにするまで"
        case .ko: return "끌 때까지"
        }
    }
    var afterTen: String {
        switch self {
        case .en: return "After 10 s of cooling"
        case .ru: return "После 10 с остывания"
        case .de: return "Nach 10 s Abkühlung"
        case .es: return "Tras 10 s de enfriamiento"
        case .fr: return "Après 10 s sous le seuil"
        case .it: return "Dopo 10 s di calo"
        case .pl: return "Po 10 s chłodzenia"
        case .pt: return "Após 10 s a arrefecer"
        case .tr: return "10 sn soğumadan sonra"
        case .uk: return "Після 10 с охолодження"
        case .hy: return "10 վ հովացումից հետո"
        case .hi: return "10 सेकंड ठंडा होने पर"
        case .zhHans: return "降温 10 秒后"
        case .zhHant: return "降溫 10 秒後"
        case .ja: return "温度低下から10秒後"
        case .ko: return "냉각 10초 후"
        }
    }
    var afterCheck: String {
        switch self {
        case .en: return "After 10–13 s of cooling"
        case .ru: return "После 10–13 с остывания"
        case .de: return "Nach 10–13 s Abkühlung"
        case .es: return "Tras 10–13 s de enfriamiento"
        case .fr: return "Après 10–13 s sous le seuil"
        case .it: return "Dopo 10–13 s di calo"
        case .pl: return "Po 10–13 s chłodzenia"
        case .pt: return "Após 10–13 s a arrefecer"
        case .tr: return "10–13 sn soğumadan sonra"
        case .uk: return "Після 10–13 с охолодження"
        case .hy: return "10–13 վ հովացումից հետո"
        case .hi: return "10–13 सेकंड ठंडा होने पर"
        case .zhHans: return "降温 10–13 秒后"
        case .zhHant: return "降溫 10–13 秒後"
        case .ja: return "温度低下から10～13秒後"
        case .ko: return "냉각 10~13초 후"
        }
    }
    var releaseTemperature: String {
        switch self {
        case .en: return "handoff temperature"
        case .ru: return "температуру возврата"
        case .de: return "Rückgabetemperatur"
        case .es: return "temperatura de retorno"
        case .fr: return "température de retour"
        case .it: return "temperatura di ritorno"
        case .pl: return "temperaturę powrotu"
        case .pt: return "temperatura de retorno"
        case .tr: return "dönüş sıcaklığı"
        case .uk: return "температуру повернення"
        case .hy: return "վերադարձի ջերմաստիճանը"
        case .hi: return "वापसी का तापमान"
        case .zhHans: return "交还控制权的温度"
        case .zhHant: return "交還控制權的溫度"
        case .ja: return "制御を戻す温度"
        case .ko: return "복귀 온도"
        }
    }
    var autoReturn: String {
        switch self {
        case .en: return "Automatically return control to macOS"
        case .ru: return "Автовозврат в macOS"
        case .de: return "Automatisch an macOS zurückgeben"
        case .es: return "Devolver el control a macOS automáticamente"
        case .fr: return "Retour automatique à macOS"
        case .it: return "Ritorno automatico a macOS"
        case .pl: return "Automatyczny powrót do macOS"
        case .pt: return "Retorno automático ao macOS"
        case .tr: return "Denetimi otomatik olarak macOS’e devret"
        case .uk: return "Автоповернення до macOS"
        case .hy: return "Ինքնաշխատ վերադարձ macOS-ին"
        case .hi: return "अपने आप macOS को नियंत्रण लौटाएँ"
        case .zhHans: return "自动交还给 macOS"
        case .zhHant: return "自動交還給 macOS"
        case .ja: return "自動でmacOSに制御を戻す"
        case .ko: return "자동으로 macOS 제어로 복귀"
        }
    }
    var handoffHint: String {
        switch self {
        case .en: return "Boreal returns control to macOS when both temperatures stay at or below this value. Even when this option is off, macOS takes over during sleep or if an error occurs."
        case .ru: return "Когда обе температуры не выше выбранной, Boreal передаёт вентиляторы macOS. При отключении сохраняется защитный возврат при сбоях и сне."
        case .de: return "Sind beide Temperaturen höchstens so hoch wie dieser Wert, übernimmt macOS. Bei Fehlern oder im Ruhezustand gilt dies auch bei deaktivierter Option."
        case .es: return "macOS retoma el control cuando ambas temperaturas se mantienen en este valor o por debajo. En reposo o ante un fallo, lo retoma aunque la opción esté desactivada."
        case .fr: return "macOS reprend le contrôle si les deux températures restent au niveau du seuil ou en dessous. En cas d’erreur ou de veille, le retour reste actif même si cette option est désactivée."
        case .it: return "macOS riprende il controllo se entrambe le temperature restano pari o inferiori al valore scelto. In caso di errore o stop del Mac, lo riprende anche con l’opzione disattivata."
        case .pl: return "macOS przejmuje sterowanie, gdy obie temperatury pozostają na tym poziomie lub niższym. W razie błędu lub uśpienia robi to nawet po wyłączeniu tej opcji."
        case .pt: return "O macOS retoma o controlo se ambas as temperaturas se mantiverem iguais ou inferiores ao limite. Em repouso ou em caso de erro, retoma-o mesmo com a opção desativada."
        case .tr: return "İki sıcaklık da bu değerde veya altında kalırsa macOS denetimi devralır. Uyku veya hata durumunda bu seçenek kapalı olsa bile macOS devralır."
        case .uk: return "macOS відновлює керування, коли обидві температури не перевищують вибрану. У разі збою чи переходу в режим сну керування повертається навіть за вимкненої опції."
        case .hy: return "Երբ երկու ջերմաստիճաններն էլ չեն գերազանցում ընտրված արժեքը, կառավարումը վերադառնում է macOS-ին։ Խափանման կամ քնի դեպքում այն վերադառնում է նույնիսկ եթե այս տարբերակն անջատված է։"
        case .hi: return "दोनों तापमान इस सीमा पर या इससे नीचे रहने पर macOS नियंत्रण लेता है। यह विकल्प बंद होने पर भी स्लीप या त्रुटि की स्थिति में नियंत्रण macOS को लौटता है।"
        case .zhHans: return "当两个温度都持续不高于设定值时，macOS 将重新接管。即使关闭此选项，发生故障或进入睡眠时也会交还控制权。"
        case .zhHant: return "當兩個溫度都持續不高於設定值時，macOS 將重新接管。即使關閉此選項，發生故障或進入睡眠時也會交還控制權。"
        case .ja: return "両方の温度が設定値以下に保たれると制御がmacOSに戻ります。オフでもスリープ時やエラー発生時にはmacOSに戻ります。"
        case .ko: return "두 온도가 모두 설정값 이하로 유지되면 macOS가 제어합니다. 이 옵션을 꺼도 잠자기 상태나 오류 발생 시에는 macOS로 복귀합니다."
        }
    }
}

// Curve editor
extension Strings {
    var baseCurve: String {
        switch self {
        case .en: return "Base curve. "
        case .ru: return "Базовая кривая. "
        case .de: return "Basiskurve. "
        case .es: return "Curva base. "
        case .fr: return "Courbe de base. "
        case .it: return "Curva di base. "
        case .pl: return "Krzywa bazowa. "
        case .pt: return "Curva base. "
        case .tr: return "Temel eğri. "
        case .uk: return "Базова крива. "
        case .hy: return "Հիմնական կոր։ "
        case .hi: return "मूल वक्र। "
        case .zhHans: return "基础曲线。"
        case .zhHant: return "基礎曲線。"
        case .ja: return "基本カーブ。"
        case .ko: return "기본 곡선. "
        }
    }
    func curvePoint(_ temperature: String, _ percent: Int) -> String {
        switch self {
        case .en: return "\(temperature) at \(percent) percent"
        case .ru: return "\(temperature) — \(percent) процентов"
        case .de: return "\(temperature) bei \(percent) Prozent"
        case .es: return "\(temperature) al \(percent) por ciento"
        case .fr: return "\(temperature) à \(percent) pour cent"
        case .it: return "\(temperature) al \(percent) per cento"
        case .pl: return "\(temperature) przy \(percent) procent"
        case .pt: return "\(temperature) a \(percent) por cento"
        case .tr: return "\(temperature) için yüzde \(percent)"
        case .uk: return "\(temperature) — \(percent) відсотків"
        case .hy: return "\(temperature) դեպքում՝ \(percent) տոկոս"
        case .hi: return "\(temperature) पर \(percent) प्रतिशत"
        case .zhHans: return "\(temperature) 时为百分之 \(percent)"
        case .zhHant: return "\(temperature) 時為百分之 \(percent)"
        case .ja: return "\(temperature)で\(percent)パーセント"
        case .ko: return "\(temperature)에서 \(percent)퍼센트"
        }
    }
    var fanSpeed: String {
        switch self {
        case .en: return "fan speed "
        case .ru: return "обороты "
        case .de: return "Drehzahl "
        case .es: return "velocidad "
        case .fr: return "vitesse "
        case .it: return "velocità "
        case .pl: return "obroty "
        case .pt: return "velocidade "
        case .tr: return "fan hızı "
        case .uk: return "оберти "
        case .hy: return "արագությունը "
        case .hi: return "पंखों की गति "
        case .zhHans: return "风扇转速"
        case .zhHant: return "風扇轉速"
        case .ja: return "ファン回転数"
        case .ko: return "팬 속도 "
        }
    }
    func baseSpeed(_ temperature: Int) -> String {
        switch self {
        case .en: return "Base speed at \(temperature) °C"
        case .ru: return "Базовые обороты при \(temperature) °C"
        case .de: return "Basisdrehzahl bei \(temperature) °C"
        case .es: return "Velocidad inicial a \(temperature) °C"
        case .fr: return "Vitesse initiale à \(temperature) °C"
        case .it: return "Velocità iniziale a \(temperature) °C"
        case .pl: return "Obroty bazowe przy \(temperature) °C"
        case .pt: return "Velocidade inicial a \(temperature) °C"
        case .tr: return "\(temperature) °C’de başlangıç hızı"
        case .uk: return "Базові оберти за \(temperature) °C"
        case .hy: return "Սկզբ. արագությունը \(temperature) °C-ում"
        case .hi: return "\(temperature) °C पर शुरुआती गति"
        case .zhHans: return "\(temperature) °C 时的基础转速"
        case .zhHant: return "\(temperature) °C 時的基礎轉速"
        case .ja: return "\(temperature) °Cでの基本回転数"
        case .ko: return "\(temperature) °C에서 기본 속도"
        }
    }
    func middleSpeed(_ temperature: String) -> String {
        switch self {
        case .en: return "At \(temperature)"
        case .ru: return "При \(temperature)"
        case .de: return "Bei \(temperature)"
        case .es: return "A \(temperature)"
        case .fr: return "À \(temperature)"
        case .it: return "A \(temperature)"
        case .pl: return "Przy \(temperature)"
        case .pt: return "A \(temperature)"
        case .tr: return "\(temperature) için hız"
        case .uk: return "За \(temperature)"
        case .hy: return "\(temperature) դեպքում"
        case .hi: return "\(temperature) पर"
        case .zhHans: return "温度为 \(temperature) 时"
        case .zhHant: return "溫度為 \(temperature) 時"
        case .ja: return "\(temperature)での回転数"
        case .ko: return "\(temperature)에서 속도"
        }
    }
    var maximumAt: String {
        switch self {
        case .en: return "Full speed at"
        case .ru: return "Максимум при"
        case .de: return "Maximum bei"
        case .es: return "Máximo a"
        case .fr: return "Maximum à"
        case .it: return "Massimo a"
        case .pl: return "Maksimum przy"
        case .pt: return "Máximo a"
        case .tr: return "Tam hız sıcaklığı"
        case .uk: return "Максимум за"
        case .hy: return "Առավելագույնը"
        case .hi: return "पूरी गति का तापमान"
        case .zhHans: return "全速温度"
        case .zhHant: return "全速溫度"
        case .ja: return "最大になる温度"
        case .ko: return "최고 속도 도달 온도"
        }
    }
    var maxTemperature: String {
        switch self {
        case .en: return "full speed temperature"
        case .ru: return "температуру максимума"
        case .de: return "Temperatur für volle Drehzahl"
        case .es: return "temperatura de velocidad máxima"
        case .fr: return "température de vitesse maximale"
        case .it: return "temperatura di velocità massima"
        case .pl: return "temperaturę pełnych obrotów"
        case .pt: return "temperatura de velocidade máxima"
        case .tr: return "tam hız sıcaklığı"
        case .uk: return "температуру максимуму"
        case .hy: return "առավելագույն արագության ջերմաստիճանը"
        case .hi: return "पूरी गति का तापमान"
        case .zhHans: return "全速温度"
        case .zhHant: return "全速溫度"
        case .ja: return "最大回転数にする温度"
        case .ko: return "최고 속도 온도"
        }
    }
    var rate: String {
        switch self {
        case .en: return "Ramp rate"
        case .ru: return "Темп разгона"
        case .de: return "Drehzahlanstieg"
        case .es: return "Aceleración"
        case .fr: return "Accélération"
        case .it: return "Accelerazione"
        case .pl: return "Tempo wzrostu"
        case .pt: return "Aceleração"
        case .tr: return "Hızlanma"
        case .uk: return "Темп розгону"
        case .hy: return "Արագացում"
        case .hi: return "गति बढ़ने की दर"
        case .zhHans: return "加速速率"
        case .zhHant: return "加速速率"
        case .ja: return "加速の速さ"
        case .ko: return "가속 속도"
        }
    }
    func rateValue(_ rate: Int) -> String {
        switch self {
        case .en: return "≈ \(rate) RPM per second"
        case .ru: return "≈ \(rate) об/мин за секунду"
        case .de: return "≈ \(rate) U/min pro Sekunde"
        case .es: return "≈ \(rate) rpm por segundo"
        case .fr: return "≈ \(rate) tr/min par seconde"
        case .it: return "≈ \(rate) giri/min al secondo"
        case .pl: return "≈ \(rate) obr./min na sekundę"
        case .pt: return "≈ \(rate) rpm por segundo"
        case .tr: return "Saniyede ≈ \(rate) dev/dk"
        case .uk: return "≈ \(rate) об/хв за секунду"
        case .hy: return "≈ \(rate) պտ/ր մեկ վայրկյանում"
        case .hi: return "लगभग \(rate) RPM प्रति सेकंड"
        case .zhHans: return "每秒约增加 \(rate) 转/分"
        case .zhHant: return "每秒約增加 \(rate) 轉/分"
        case .ja: return "毎秒約\(rate) rpm"
        case .ko: return "초당 약 \(rate) RPM"
        }
    }
    var gentle: String {
        switch self {
        case .en: return "Gentle"
        case .ru: return "Мягкий"
        case .de: return "Sanft"
        case .es: return "Suave"
        case .fr: return "Douce"
        case .it: return "Lenta"
        case .pl: return "Łagodne"
        case .pt: return "Suave"
        case .tr: return "Yavaş"
        case .uk: return "М’який"
        case .hy: return "Մեղմ"
        case .hi: return "धीमी"
        case .zhHans: return "缓慢"
        case .zhHant: return "緩慢"
        case .ja: return "ゆっくり"
        case .ko: return "느리게"
        }
    }
    var normal: String {
        switch self {
        case .en: return "Normal"
        case .ru: return "Обычный"
        case .de: return "Normal"
        case .es: return "Normal"
        case .fr: return "Normale"
        case .it: return "Normale"
        case .pl: return "Normalne"
        case .pt: return "Normal"
        case .tr: return "Normal"
        case .uk: return "Звичайний"
        case .hy: return "Սովորական"
        case .hi: return "सामान्य"
        case .zhHans: return "标准"
        case .zhHant: return "標準"
        case .ja: return "標準"
        case .ko: return "보통"
        }
    }
    var fast: String {
        switch self {
        case .en: return "Fast"
        case .ru: return "Быстрый"
        case .de: return "Schnell"
        case .es: return "Rápida"
        case .fr: return "Rapide"
        case .it: return "Rapida"
        case .pl: return "Szybkie"
        case .pt: return "Rápida"
        case .tr: return "Hızlı"
        case .uk: return "Швидкий"
        case .hy: return "Արագ"
        case .hi: return "तेज़"
        case .zhHans: return "快速"
        case .zhHant: return "快速"
        case .ja: return "速い"
        case .ko: return "빠르게"
        }
    }
    var off: String {
        switch self {
        case .en: return "Off"
        case .ru: return "Выкл."
        case .de: return "Aus"
        case .es: return "No"
        case .fr: return "Non"
        case .it: return "No"
        case .pl: return "Wył."
        case .pt: return "Não"
        case .tr: return "Kapalı"
        case .uk: return "Вимк."
        case .hy: return "Անջատված"
        case .hi: return "बंद"
        case .zhHans: return "关闭"
        case .zhHant: return "關閉"
        case .ja: return "オフ"
        case .ko: return "끔"
        }
    }
    var fromThreshold: String {
        switch self {
        case .en: return "At threshold"
        case .ru: return "С порога"
        case .de: return "Ab Schwelle"
        case .es: return "En el umbral"
        case .fr: return "Au seuil"
        case .it: return "Alla soglia"
        case .pl: return "Od progu"
        case .pt: return "No limite"
        case .tr: return "Eşikte"
        case .uk: return "Від порога"
        case .hy: return "Շեմից"
        case .hi: return "सीमा पर"
        case .zhHans: return "达到阈值时"
        case .zhHant: return "達到臨界值時"
        case .ja: return "開始温度から"
        case .ko: return "시작 온도부터"
        }
    }
    var inAdvance: String {
        switch self {
        case .en: return "Early"
        case .ru: return "Заранее"
        case .de: return "Frühzeitig"
        case .es: return "Anticipada"
        case .fr: return "Anticipée"
        case .it: return "Anticipata"
        case .pl: return "Wcześniej"
        case .pt: return "Antecipada"
        case .tr: return "Erken"
        case .uk: return "Заздалегідь"
        case .hy: return "Նախապես"
        case .hi: return "पहले से"
        case .zhHans: return "提前启动"
        case .zhHant: return "提前啟動"
        case .ja: return "早めに"
        case .ko: return "미리"
        }
    }
    var offDetail: String {
        switch self {
        case .en: return "Fan speed follows the curve regardless of power. At 90 °C the fans go straight to full speed."
        case .ru: return "Скорость следует кривой без поправки на мощность. При 90 °C сразу максимум."
        case .de: return "Die Drehzahl folgt der Kurve unabhängig von der Leistung. Bei 90 °C sofort volle Drehzahl."
        case .es: return "La velocidad sigue la curva sin considerar la potencia. Máximo inmediato a 90 °C."
        case .fr: return "La vitesse suit la courbe quelle que soit la puissance. Maximum immédiat à 90 °C."
        case .it: return "La velocità segue la curva indipendentemente dalla potenza. Massimo immediato a 90 °C."
        case .pl: return "Obroty zgodne z krzywą niezależnie od mocy. Przy 90 °C od razu maksimum."
        case .pt: return "A velocidade segue a curva independentemente da potência. Máximo imediato aos 90 °C."
        case .tr: return "Hız, güçten bağımsız olarak eğriyi izler. 90 °C’de hemen tam hıza geçer."
        case .uk: return "Оберти відповідають кривій без поправки на потужність. За 90 °C одразу максимум."
        case .hy: return "Արագությունը հետևում է կորին՝ անկախ հզորությունից։ 90 °C-ում անմիջապես առավելագույնը։"
        case .hi: return "गति पावर से स्वतंत्र होकर वक्र के अनुसार बदलती है। 90 °C पर तुरंत पूरी गति।"
        case .zhHans: return "转速遵循曲线，不随功耗调整。达到 90 °C 时立即全速运转。"
        case .zhHant: return "轉速遵循曲線，不隨功耗調整。達到 90 °C 時立即全速運轉。"
        case .ja: return "電力にかかわらずカーブに従います。90 °Cで直ちに最大回転数になります。"
        case .ko: return "전력에 관계없이 곡선을 따릅니다. 90 °C에서 즉시 최고 속도로 작동합니다."
        }
    }
    func steadyDetail(_ temperature: Int) -> String {
        switch self {
        case .en: return "Cooling starts at \(temperature) °C. Under sustained load, Boreal may exceed the curve. At 90 °C the fans go straight to full speed."
        case .ru: return "Старт с \(temperature) °C. При длительной нагрузке Boreal может поднять обороты выше кривой. При 90 °C сразу максимум."
        case .de: return "Start bei \(temperature) °C. Bei Dauerlast kann die Drehzahl über der Kurve liegen. Bei 90 °C sofort volle Drehzahl."
        case .es: return "Inicio a \(temperature) °C. Con carga sostenida, la velocidad puede superar la curva. Máximo inmediato a 90 °C."
        case .fr: return "Départ à \(temperature) °C. En charge prolongée, la vitesse peut dépasser la courbe. Maximum immédiat à 90 °C."
        case .it: return "Avvio a \(temperature) °C. Con carico prolungato la velocità può superare la curva. Massimo immediato a 90 °C."
        case .pl: return "Start przy \(temperature) °C. Przy długim obciążeniu obroty mogą przekroczyć krzywą. Przy 90 °C od razu maksimum."
        case .pt: return "Início a \(temperature) °C. Com carga prolongada, a velocidade pode exceder a curva. Máximo imediato aos 90 °C."
        case .tr: return "\(temperature) °C’de başlar. Sürekli yük altında hız eğriyi aşabilir. 90 °C’de hemen tam hıza geçer."
        case .uk: return "Пуск із \(temperature) °C. За тривалого навантаження оберти можуть перевищувати криву. За 90 °C одразу максимум."
        case .hy: return "Մեկնարկը՝ \(temperature) °C-ից։ Երկարատև բեռի դեպքում արագությունը կարող է գերազանցել կորի արժեքը։ 90 °C-ում անմիջապես առավելագույնը։"
        case .hi: return "\(temperature) °C से शुरुआत। लगातार लोड पर गति वक्र से अधिक हो सकती है। 90 °C पर तुरंत पूरी गति।"
        case .zhHans: return "从 \(temperature) °C 开始。持续负载下转速可能高于曲线。达到 90 °C 时立即全速运转。"
        case .zhHant: return "從 \(temperature) °C 開始。持續負載下轉速可能高於曲線。達到 90 °C 時立即全速運轉。"
        case .ja: return "\(temperature) °Cで開始します。負荷が続くとカーブを超える場合があります。90 °Cで直ちに最大回転数になります。"
        case .ko: return "\(temperature) °C에서 시작합니다. 부하가 지속되면 곡선보다 빨라질 수 있습니다. 90 °C에서 즉시 최고 속도로 작동합니다."
        }
    }
    func earlyDetail(_ temperature: Int) -> String {
        switch self {
        case .en: return "Cooling starts at \(temperature) °C after 3 s at 35 W or more. Speed may exceed the curve. At 90 °C the fans go straight to full speed."
        case .ru: return "При мощности от 35 Вт в течение 3 с старт с \(temperature) °C. Обороты могут быть выше кривой. При 90 °C сразу максимум."
        case .de: return "Ab 35 W für 3 s Start bei \(temperature) °C. Die Drehzahl kann über der Kurve liegen. Bei 90 °C sofort volle Drehzahl."
        case .es: return "Inicio a \(temperature) °C tras 3 s a 35 W o más. La velocidad puede superar la curva. Máximo inmediato a 90 °C."
        case .fr: return "Départ à \(temperature) °C après 3 s à 35 W ou plus. La vitesse peut dépasser la courbe. Maximum immédiat à 90 °C."
        case .it: return "Avvio a \(temperature) °C dopo 3 s ad almeno 35 W. La velocità può superare la curva. Massimo immediato a 90 °C."
        case .pl: return "Start przy \(temperature) °C po 3 s z mocą co najmniej 35 W. Obroty mogą przekroczyć krzywą. Przy 90 °C od razu maksimum."
        case .pt: return "Início a \(temperature) °C após 3 s com 35 W ou mais. A velocidade pode exceder a curva. Máximo imediato aos 90 °C."
        case .tr: return "Güç 3 sn boyunca en az 35 W ise \(temperature) °C’de başlar. Hız eğriyi aşabilir. 90 °C’de hemen tam hıza geçer."
        case .uk: return "За потужності від 35 Вт протягом 3 с пуск із \(temperature) °C. Оберти можуть перевищувати криву. За 90 °C одразу максимум."
        case .hy: return "Եթե հզորությունը 3 վ առնվազն 35 Վտ է, մեկնարկը՝ \(temperature) °C-ից։ Արագությունը կարող է գերազանցել կորի արժեքը։ 90 °C-ում անմիջապես առավելագույնը։"
        case .hi: return "3 सेकंड तक कम से कम 35 W रहने पर \(temperature) °C से शुरुआत। गति वक्र से अधिक हो सकती है। 90 °C पर तुरंत पूरी गति।"
        case .zhHans: return "功耗达到 35 W 并持续 3 秒后，从 \(temperature) °C 开始。转速可能高于曲线。达到 90 °C 时立即全速运转。"
        case .zhHant: return "功耗達到 35 W 並持續 3 秒後，從 \(temperature) °C 開始。轉速可能高於曲線。達到 90 °C 時立即全速運轉。"
        case .ja: return "35 W以上が3秒続くと\(temperature) °Cで開始します。回転数がカーブを超える場合があります。90 °Cで直ちに最大回転数になります。"
        case .ko: return "35 W 이상이 3초간 유지되면 \(temperature) °C에서 시작합니다. 속도가 곡선을 넘을 수 있습니다. 90 °C에서 즉시 최고 속도로 작동합니다."
        }
    }
    var back: String {
        switch self {
        case .en: return "Go back without saving"
        case .ru: return "Назад без сохранения"
        case .de: return "Zurück ohne Speichern"
        case .es: return "Volver sin guardar"
        case .fr: return "Retour sans enregistrer"
        case .it: return "Indietro senza salvare"
        case .pl: return "Wróć bez zapisywania"
        case .pt: return "Voltar sem guardar"
        case .tr: return "Kaydetmeden dön"
        case .uk: return "Назад без збереження"
        case .hy: return "Հետ՝ առանց պահպանելու"
        case .hi: return "सहेजे बिना लौटें"
        case .zhHans: return "返回且不保存"
        case .zhHant: return "返回且不儲存"
        case .ja: return "保存せずに戻る"
        case .ko: return "저장하지 않고 돌아가기"
        }
    }
    var reset: String {
        switch self {
        case .en: return "Reset"
        case .ru: return "Сбросить"
        case .de: return "Zurücksetzen"
        case .es: return "Restablecer"
        case .fr: return "Réinitialiser"
        case .it: return "Ripristina"
        case .pl: return "Przywróć"
        case .pt: return "Repor"
        case .tr: return "Sıfırla"
        case .uk: return "Скинути"
        case .hy: return "Վերակայել"
        case .hi: return "रीसेट करें"
        case .zhHans: return "重置"
        case .zhHant: return "重設"
        case .ja: return "リセット"
        case .ko: return "재설정"
        }
    }
    var resetHint: String {
        switch self {
        case .en: return "Restore the default curve in the editor"
        case .ru: return "Вернуть стандартные значения в редакторе"
        case .de: return "Standardkurve im Editor wiederherstellen"
        case .es: return "Restaurar la curva predeterminada en el editor"
        case .fr: return "Rétablir la courbe par défaut dans l’éditeur"
        case .it: return "Ripristina la curva predefinita nell’editor"
        case .pl: return "Przywróć domyślną krzywą w edytorze"
        case .pt: return "Repor a curva predefinida no editor"
        case .tr: return "Düzenleyicide saptanmış eğriyi geri yükle"
        case .uk: return "Відновити типову криву в редакторі"
        case .hy: return "Վերականգնել սկզբնական կորը խմբագրիչում"
        case .hi: return "संपादक में डिफ़ॉल्ट वक्र वापस लाएँ"
        case .zhHans: return "恢复编辑器中的默认曲线"
        case .zhHant: return "恢復編輯器中的預設曲線"
        case .ja: return "エディタのカーブを初期設定に戻す"
        case .ko: return "편집기에서 기본 곡선 복원"
        }
    }
    var speedRPM: String {
        switch self {
        case .en: return "Speed, RPM"
        case .ru: return "Обороты, об/мин"
        case .de: return "Drehzahl, U/min"
        case .es: return "Velocidad, rpm"
        case .fr: return "Vitesse, tr/min"
        case .it: return "Velocità, giri/min"
        case .pl: return "Obroty, obr./min"
        case .pt: return "Velocidade, rpm"
        case .tr: return "Hız, dev/dk"
        case .uk: return "Оберти, об/хв"
        case .hy: return "Արագություն, պտ/ր"
        case .hi: return "गति, RPM"
        case .zhHans: return "转速，转/分"
        case .zhHant: return "轉速，轉/分"
        case .ja: return "回転数（rpm）"
        case .ko: return "속도, RPM"
        }
    }
    var speedPercent: String {
        switch self {
        case .en: return "Speed, %"
        case .ru: return "Обороты, %"
        case .de: return "Drehzahl, %"
        case .es: return "Velocidad, %"
        case .fr: return "Vitesse, %"
        case .it: return "Velocità, %"
        case .pl: return "Obroty, %"
        case .pt: return "Velocidade, %"
        case .tr: return "Hız, %"
        case .uk: return "Оберти, %"
        case .hy: return "Արագություն, %"
        case .hi: return "गति, %"
        case .zhHans: return "转速，%"
        case .zhHant: return "轉速，%"
        case .ja: return "回転数（%）"
        case .ko: return "속도, %"
        }
    }
    var temperatureSource: String {
        switch self {
        case .en: return "Higher of CPU and GPU"
        case .ru: return "По более высокой температуре"
        case .de: return "Höherer Wert von CPU und GPU"
        case .es: return "Mayor temperatura de CPU y GPU"
        case .fr: return "Température CPU ou GPU la plus élevée"
        case .it: return "Temperatura più alta tra CPU e GPU"
        case .pl: return "Wyższa temperatura CPU lub GPU"
        case .pt: return "Temperatura mais alta da CPU e GPU"
        case .tr: return "Yüksek olan CPU veya GPU sıcaklığı"
        case .uk: return "За вищою температурою CPU або GPU"
        case .hy: return "Ըստ ավելի բարձր ջերմաստիճանի"
        case .hi: return "CPU और GPU में से अधिक तापमान"
        case .zhHans: return "取 CPU 和 GPU 温度的较高值"
        case .zhHant: return "取 CPU 和 GPU 溫度的較高值"
        case .ja: return "CPUとGPUの高い方の温度"
        case .ko: return "CPU와 GPU 중 더 높은 온도"
        }
    }
    var fullSpeed: String {
        switch self {
        case .en: return "Full fan speed"
        case .ru: return "Максимальные обороты"
        case .de: return "Maximale Drehzahl"
        case .es: return "Velocidad máxima"
        case .fr: return "Vitesse maximale"
        case .it: return "Velocità massima"
        case .pl: return "Maksymalne obroty"
        case .pt: return "Velocidade máxima"
        case .tr: return "En yüksek fan hızı"
        case .uk: return "Максимальні оберти"
        case .hy: return "Առավելագույն արագություն"
        case .hi: return "पंखों की अधिकतम गति"
        case .zhHans: return "最高转速"
        case .zhHant: return "最高轉速"
        case .ja: return "最大回転数"
        case .ko: return "최고 팬 속도"
        }
    }
    func fullWarning(_ temperature: Int) -> String {
        switch self {
        case .en: return "When the CPU or GPU reaches \(temperature) °C, Boreal immediately requests 100% fan speed. Noise may increase sharply."
        case .ru: return "При \(temperature) °C на процессоре или графике Boreal сразу запросит 100 % оборотов. Уровень шума может резко вырасти."
        case .de: return "Erreicht die CPU oder GPU \(temperature) °C, fordert Boreal sofort 100 % an. Die Lüfter können plötzlich laut werden."
        case .es: return "Cuando la CPU o la GPU alcance \(temperature) °C, Boreal solicitará el 100 % de velocidad de inmediato. El ruido puede aumentar de golpe."
        case .fr: return "Dès que le CPU ou le GPU atteint \(temperature) °C, Boreal demande 100 % de la vitesse. Le bruit peut augmenter brusquement."
        case .it: return "Quando CPU o GPU raggiunge \(temperature) °C, Boreal richiede subito il 100% della velocità. Il rumore può aumentare di colpo."
        case .pl: return "Gdy CPU lub GPU osiągnie \(temperature) °C, Boreal od razu zażąda 100% obrotów. Hałas może gwałtownie wzrosnąć."
        case .pt: return "Quando a CPU ou a GPU atingir \(temperature) °C, o Boreal pedirá imediatamente 100% da velocidade. O ruído pode aumentar de repente."
        case .tr: return "CPU veya GPU \(temperature) °C’ye ulaştığında Boreal hemen %100 hız ister. Gürültü aniden artabilir."
        case .uk: return "Коли процесор або графіка досягне \(temperature) °C, Boreal одразу запросить 100 % обертів. Шум може різко зрости."
        case .hy: return "Երբ CPU-ն կամ GPU-ն հասնի \(temperature) °C-ի, Boreal-ն անմիջապես կպահանջի 100% արագություն։ Աղմուկը կարող է կտրուկ աճել։"
        case .hi: return "CPU या GPU का तापमान \(temperature) °C होने पर Boreal तुरंत 100% गति का अनुरोध करेगा। शोर अचानक बढ़ सकता है।"
        case .zhHans: return "CPU 或 GPU 达到 \(temperature) °C 时，Boreal 会立即请求 100% 转速，噪声可能突然增大。"
        case .zhHant: return "CPU 或 GPU 達到 \(temperature) °C 時，Boreal 會立即請求 100% 轉速，噪音可能突然增大。"
        case .ja: return "CPUまたはGPUが\(temperature) °Cに達すると、直ちに回転数を100%にします。急に音が大きくなることがあります。"
        case .ko: return "CPU 또는 GPU가 \(temperature) °C에 도달하면 Boreal이 즉시 100% 속도를 요청합니다. 소음이 갑자기 커질 수 있습니다."
        }
    }
    func fullHandoff(_ temperature: Int) -> String {
        switch self {
        case .en: return "macOS takes over after both temperatures stay at or below \(temperature) °C for 10 seconds."
        case .ru: return "При остывании до \(temperature) °C и ниже через 10 с управление вернётся в macOS."
        case .de: return "Bleiben beide Temperaturen 10 s lang bei höchstens \(temperature) °C, übernimmt macOS."
        case .es: return "macOS retoma el control si ambas temperaturas se mantienen a \(temperature) °C o menos durante 10 s."
        case .fr: return "macOS reprend le contrôle si les deux températures restent à \(temperature) °C ou moins pendant 10 s."
        case .it: return "macOS riprende il controllo se entrambe le temperature restano a \(temperature) °C o meno per 10 s."
        case .pl: return "macOS przejmie sterowanie, gdy obie temperatury utrzymają się na poziomie \(temperature) °C lub niższym przez 10 s."
        case .pt: return "O macOS retoma o controlo se ambas as temperaturas ficarem a \(temperature) °C ou menos durante 10 s."
        case .tr: return "Her iki sıcaklık da 10 sn boyunca \(temperature) °C veya altında kalırsa macOS denetimi devralır."
        case .uk: return "Якщо обидві температури не перевищуватимуть \(temperature) °C протягом 10 с, macOS відновить керування."
        case .hy: return "Եթե երկու ջերմաստիճաններն էլ 10 վ չեն գերազանցում \(temperature) °C-ը, կառավարումը վերադառնում է macOS-ին։"
        case .hi: return "दोनों तापमान 10 सेकंड तक \(temperature) °C या उससे नीचे रहने पर macOS नियंत्रण लेगा।"
        case .zhHans: return "两个温度都不高于 \(temperature) °C 并持续 10 秒后，macOS 将重新接管。"
        case .zhHant: return "兩個溫度都不高於 \(temperature) °C 並持續 10 秒後，macOS 將重新接管。"
        case .ja: return "両方の温度が\(temperature) °C以下の状態が10秒続くと、制御がmacOSに戻ります。"
        case .ko: return "두 온도가 모두 \(temperature) °C 이하로 10초간 유지되면 macOS가 다시 제어합니다."
        }
    }
    var fullManual: String {
        switch self {
        case .en: return "Automatic handoff is off. Turn off auto cooling to reduce fan speed."
        case .ru: return "Автовозврат выключен. Для снижения оборотов потребуется отключить автоохлаждение."
        case .de: return "Automatische Rückgabe deaktiviert. Schalte die automatische Kühlung aus, um die Drehzahl zu senken."
        case .es: return "Retorno automático desactivado. Para reducir la velocidad, desactiva la refrigeración automática."
        case .fr: return "Le retour automatique est désactivé. Désactivez le refroidissement automatique pour ralentir les ventilateurs."
        case .it: return "Ritorno automatico disattivato. Per ridurre la velocità, disattiva il raffreddamento automatico."
        case .pl: return "Automatyczny powrót jest wyłączony. Aby zmniejszyć obroty, wyłącz automatyczne chłodzenie."
        case .pt: return "Retorno automático desativado. Desative o arrefecimento automático para reduzir a velocidade."
        case .tr: return "Otomatik devir kapalı. Hızı düşürmek için otomatik soğutmayı kapatın."
        case .uk: return "Автоповернення вимкнено. Для зниження обертів вимкніть автоохолодження."
        case .hy: return "Ինքնաշխատ վերադարձն անջատված է։ Արագությունը նվազեցնելու համար անջատեք ինքնաշխատ հովացումը։"
        case .hi: return "अपने आप नियंत्रण लौटाना बंद है। गति घटाने के लिए ऑटो कूलिंग बंद करें।"
        case .zhHans: return "自动交还已关闭。要降低转速，请关闭自动散热。"
        case .zhHant: return "自動交還已關閉。要降低轉速，請關閉自動散熱。"
        case .ja: return "自動復帰はオフです。回転数を下げるには自動冷却をオフにしてください。"
        case .ko: return "자동 복귀가 꺼져 있습니다. 속도를 낮추려면 자동 냉각을 끄세요."
        }
    }
    var savedCurve: String {
        switch self {
        case .en: return "Your gradual curve settings will be kept."
        case .ru: return "Настройки плавной кривой сохранятся."
        case .de: return "Die Einstellungen der sanften Kurve bleiben erhalten."
        case .es: return "Se conservarán los ajustes de la curva gradual."
        case .fr: return "Les réglages de la courbe progressive seront conservés."
        case .it: return "Le impostazioni della curva graduale saranno conservate."
        case .pl: return "Ustawienia płynnej krzywej zostaną zachowane."
        case .pt: return "As definições da curva gradual serão mantidas."
        case .tr: return "Kademeli eğri ayarlarınız korunur."
        case .uk: return "Налаштування плавної кривої збережуться."
        case .hy: return "Սահուն կորի կարգավորումները կպահպանվեն։"
        case .hi: return "धीरे-धीरे गति बढ़ाने वाले वक्र की सेटिंग्ज़ बनी रहेंगी।"
        case .zhHans: return "平滑加速的曲线设置将保留。"
        case .zhHant: return "平滑加速的曲線設定將保留。"
        case .ja: return "段階的なカーブの設定は保持されます。"
        case .ko: return "점진적 곡선 설정은 유지됩니다."
        }
    }
    var cancel: String {
        switch self {
        case .en: return "Cancel"
        case .ru: return "Отмена"
        case .de: return "Abbrechen"
        case .es: return "Cancelar"
        case .fr: return "Annuler"
        case .it: return "Annulla"
        case .pl: return "Anuluj"
        case .pt: return "Cancelar"
        case .tr: return "Vazgeç"
        case .uk: return "Скасувати"
        case .hy: return "Չեղարկել"
        case .hi: return "रद्द करें"
        case .zhHans: return "取消"
        case .zhHant: return "取消"
        case .ja: return "キャンセル"
        case .ko: return "취소"
        }
    }
    var apply: String {
        switch self {
        case .en: return "Apply"
        case .ru: return "Применить"
        case .de: return "Anwenden"
        case .es: return "Aplicar"
        case .fr: return "Appliquer"
        case .it: return "Applica"
        case .pl: return "Zastosuj"
        case .pt: return "Aplicar"
        case .tr: return "Uygula"
        case .uk: return "Застосувати"
        case .hy: return "Կիրառել"
        case .hi: return "लागू करें"
        case .zhHans: return "应用"
        case .zhHant: return "套用"
        case .ja: return "適用"
        case .ko: return "적용"
        }
    }
}

// History and monitoring
extension Strings {
    func returnEntry(_ time: String, _ temperature: Int) -> String {
        switch self {
        case .en: return "Last handoff to macOS\n\(time) at \(temperature) °C\n"
        case .ru: return "Последний возврат в macOS\n\(time) при \(temperature) °C\n"
        case .de: return "Letzte Rückgabe an macOS\n\(time) bei \(temperature) °C\n"
        case .es: return "Último retorno a macOS\n\(time) a \(temperature) °C\n"
        case .fr: return "Dernier retour à macOS\n\(time) à \(temperature) °C\n"
        case .it: return "Ultimo ritorno a macOS\n\(time) a \(temperature) °C\n"
        case .pl: return "Ostatni powrót do macOS\n\(time) przy \(temperature) °C\n"
        case .pt: return "Último retorno ao macOS\n\(time) a \(temperature) °C\n"
        case .tr: return "macOS’e son devir\n\(time), \(temperature) °C\n"
        case .uk: return "Останнє повернення до macOS\n\(time) за \(temperature) °C\n"
        case .hy: return "Վերջին վերադարձը macOS-ին\n\(time), \(temperature) °C\n"
        case .hi: return "पिछली बार macOS को नियंत्रण वापसी\n\(time) पर \(temperature) °C\n"
        case .zhHans: return "上次交还给 macOS\n\(time)，\(temperature) °C\n"
        case .zhHant: return "上次交還給 macOS\n\(time)，\(temperature) °C\n"
        case .ja: return "前回macOSに制御を戻した時点\n\(time)、\(temperature) °C\n"
        case .ko: return "최근 macOS 제어 복귀\n\(time), \(temperature) °C\n"
        }
    }
    func returnSpeeds(_ leftBefore: Int, _ leftAfter: Int, _ rightBefore: Int, _ rightAfter: Int) -> String {
        switch self {
        case .en: return "Left   \(leftBefore) → \(leftAfter) RPM\nRight   \(rightBefore) → \(rightAfter) RPM"
        case .ru: return "Левый   \(leftBefore) → \(leftAfter) об/мин\nПравый   \(rightBefore) → \(rightAfter) об/мин"
        case .de: return "Links   \(leftBefore) → \(leftAfter) U/min\nRechts   \(rightBefore) → \(rightAfter) U/min"
        case .es: return "Izquierdo   \(leftBefore) → \(leftAfter) rpm\nDerecho   \(rightBefore) → \(rightAfter) rpm"
        case .fr: return "Gauche   \(leftBefore) → \(leftAfter) tr/min\nDroite   \(rightBefore) → \(rightAfter) tr/min"
        case .it: return "Sinistra   \(leftBefore) → \(leftAfter) giri/min\nDestra   \(rightBefore) → \(rightAfter) giri/min"
        case .pl: return "Lewy   \(leftBefore) → \(leftAfter) obr./min\nPrawy   \(rightBefore) → \(rightAfter) obr./min"
        case .pt: return "Esquerda   \(leftBefore) → \(leftAfter) rpm\nDireita   \(rightBefore) → \(rightAfter) rpm"
        case .tr: return "Sol   \(leftBefore) → \(leftAfter) dev/dk\nSağ   \(rightBefore) → \(rightAfter) dev/dk"
        case .uk: return "Лівий   \(leftBefore) → \(leftAfter) об/хв\nПравий   \(rightBefore) → \(rightAfter) об/хв"
        case .hy: return "Ձախ   \(leftBefore) → \(leftAfter) պտ/ր\nԱջ   \(rightBefore) → \(rightAfter) պտ/ր"
        case .hi: return "बायाँ   \(leftBefore) → \(leftAfter) RPM\nदायाँ   \(rightBefore) → \(rightAfter) RPM"
        case .zhHans: return "左侧   \(leftBefore) → \(leftAfter) 转/分\n右侧   \(rightBefore) → \(rightAfter) 转/分"
        case .zhHant: return "左側   \(leftBefore) → \(leftAfter) 轉/分\n右側   \(rightBefore) → \(rightAfter) 轉/分"
        case .ja: return "左   \(leftBefore) → \(leftAfter) rpm\n右   \(rightBefore) → \(rightAfter) rpm"
        case .ko: return "왼쪽   \(leftBefore) → \(leftAfter) RPM\n오른쪽   \(rightBefore) → \(rightAfter) RPM"
        }
    }
    var monitoringPaused: String {
        switch self {
        case .en: return "Monitoring paused."
        case .ru: return "Мониторинг приостановлен."
        case .de: return "Überwachung pausiert."
        case .es: return "Supervisión en pausa."
        case .fr: return "Suivi en pause."
        case .it: return "Monitoraggio in pausa."
        case .pl: return "Monitorowanie wstrzymane."
        case .pt: return "Monitorização em pausa."
        case .tr: return "İzleme duraklatıldı."
        case .uk: return "Моніторинг призупинено."
        case .hy: return "Դիտարկումը դադարեցված է։"
        case .hi: return "निगरानी रुकी हुई है।"
        case .zhHans: return "监测已暂停。"
        case .zhHant: return "監測已暫停。"
        case .ja: return "監視は一時停止中です。"
        case .ko: return "모니터링이 일시 정지되었습니다."
        }
    }
    var readingSensors: String {
        switch self {
        case .en: return "Reading sensors…"
        case .ru: return "Чтение датчиков…"
        case .de: return "Sensoren werden gelesen…"
        case .es: return "Leyendo sensores…"
        case .fr: return "Lecture des capteurs…"
        case .it: return "Lettura sensori…"
        case .pl: return "Odczyt czujników…"
        case .pt: return "A ler sensores…"
        case .tr: return "Sensörler okunuyor…"
        case .uk: return "Зчитуємо покази…"
        case .hy: return "Տվիչների ընթերցում…"
        case .hi: return "सेंसर पढ़े जा रहे हैं…"
        case .zhHans: return "正在读取传感器…"
        case .zhHant: return "正在讀取感測器…"
        case .ja: return "センサーを読み取り中…"
        case .ko: return "센서 읽는 중…"
        }
    }
    var fanless: String {
        switch self {
        case .en: return "This Mac has no fans."
        case .ru: return "В этой конфигурации нет вентиляторов."
        case .de: return "Dieser Mac hat keine Lüfter."
        case .es: return "Este Mac no tiene ventiladores."
        case .fr: return "Ce Mac n’a pas de ventilateur."
        case .it: return "Questo Mac non ha ventole."
        case .pl: return "Ten Mac nie ma wentylatorów."
        case .pt: return "Este Mac não tem ventoinhas."
        case .tr: return "Bu Mac’te fan yok."
        case .uk: return "У цій моделі Mac немає вентиляторів."
        case .hy: return "Այս Mac-ը չունի օդափոխիչ։"
        case .hi: return "इस Mac में पंखे नहीं हैं।"
        case .zhHans: return "此 Mac 没有风扇。"
        case .zhHant: return "此 Mac 沒有風扇。"
        case .ja: return "このMacにファンはありません。"
        case .ko: return "이 Mac에는 팬이 없습니다."
        }
    }
    var fansUnavailable: String {
        switch self {
        case .en: return "Fan data is unavailable."
        case .ru: return "Данные о вентиляторах недоступны."
        case .de: return "Keine Lüfterdaten verfügbar."
        case .es: return "Datos de ventiladores no disponibles."
        case .fr: return "Données des ventilateurs indisponibles."
        case .it: return "Dati delle ventole non disponibili."
        case .pl: return "Dane wentylatorów są niedostępne."
        case .pt: return "Dados das ventoinhas indisponíveis."
        case .tr: return "Fan verileri kullanılamıyor."
        case .uk: return "Дані про вентилятори недоступні."
        case .hy: return "Օդափոխիչների տվյալներն անհասանելի են։"
        case .hi: return "पंखों का डेटा उपलब्ध नहीं है।"
        case .zhHans: return "风扇数据不可用。"
        case .zhHant: return "風扇資料無法使用。"
        case .ja: return "ファンのデータを取得できません。"
        case .ko: return "팬 데이터를 사용할 수 없습니다."
        }
    }
    var oneAutomatic: String {
        switch self {
        case .en: return "macOS controls the fan."
        case .ru: return "Вентилятором управляет macOS."
        case .de: return "macOS steuert den Lüfter."
        case .es: return "macOS controla el ventilador."
        case .fr: return "macOS gère le ventilateur."
        case .it: return "macOS gestisce la ventola."
        case .pl: return "Wentylatorem steruje macOS."
        case .pt: return "O macOS controla a ventoinha."
        case .tr: return "Fanı macOS yönetiyor."
        case .uk: return "Вентилятором керує macOS."
        case .hy: return "Օդափոխիչը կառավարում է macOS-ը։"
        case .hi: return "पंखे को macOS नियंत्रित करता है।"
        case .zhHans: return "风扇由 macOS 控制。"
        case .zhHant: return "風扇由 macOS 控制。"
        case .ja: return "macOSがファンを制御しています。"
        case .ko: return "macOS가 팬을 제어합니다."
        }
    }
    var multipleAutomatic: String {
        switch self {
        case .en: return "macOS controls the fans."
        case .ru: return "Вентиляторами управляет macOS."
        case .de: return "macOS steuert die Lüfter."
        case .es: return "macOS controla los ventiladores."
        case .fr: return "macOS gère les ventilateurs."
        case .it: return "macOS gestisce le ventole."
        case .pl: return "Wentylatorami steruje macOS."
        case .pt: return "O macOS controla as ventoinhas."
        case .tr: return "Fanları macOS yönetiyor."
        case .uk: return "Вентиляторами керує macOS."
        case .hy: return "Օդափոխիչները կառավարում է macOS-ը։"
        case .hi: return "पंखों को macOS नियंत्रित करता है।"
        case .zhHans: return "风扇由 macOS 控制。"
        case .zhHant: return "風扇由 macOS 控制。"
        case .ja: return "macOSがファンを制御しています。"
        case .ko: return "macOS가 팬을 제어합니다."
        }
    }
    private var loginError: String {
        switch self {
        case .en: return "Couldn’t change the login setting. Check Login Items in System Settings."
        case .ru: return "Не удалось изменить автозапуск. Проверьте «Объекты входа» в настройках macOS."
        case .de: return "Autostart konnte nicht geändert werden. Prüfe die Anmeldeobjekte in den Systemeinstellungen."
        case .es: return "No se pudo modificar el inicio automático. Revisa los ítems de inicio en Ajustes del Sistema."
        case .fr: return "Impossible de modifier le lancement automatique. Vérifiez les éléments d’ouverture dans Réglages Système."
        case .it: return "Impossibile modificare l’avvio automatico. Controlla gli elementi login in Impostazioni di Sistema."
        case .pl: return "Nie udało się zmienić autostartu. Sprawdź rzeczy otwierane podczas logowania w Ustawieniach systemowych."
        case .pt: return "Não foi possível alterar o arranque automático. Verifique os elementos de início de sessão nas Definições do Sistema."
        case .tr: return "Otomatik başlatma değiştirilemedi. Sistem Ayarları’nda Giriş Öğeleri’ni denetleyin."
        case .uk: return "Не вдалося змінити автозапуск. Перевірте елементи входу в параметрах macOS."
        case .hy: return "Չհաջողվեց փոխել ինքնամեկնարկը։ Ստուգեք մուտքի տարրերը macOS-ի կարգավորումներում։"
        case .hi: return "लॉगिन सेटिंग बदल नहीं सकी। सिस्टम सेटिंग्ज़ में लॉगिन आइटम जाँचें।"
        case .zhHans: return "无法更改登录启动设置，请检查“系统设置”中的“登录项”。"
        case .zhHant: return "無法更改登入啟動設定，請檢查「系統設定」中的「登入項目」。"
        case .ja: return "自動起動を変更できません。システム設定の「ログイン項目」を確認してください。"
        case .ko: return "자동 실행을 변경할 수 없습니다. 시스템 설정에서 로그인 항목을 확인하세요."
        }
    }
    var activity: String {
        switch self {
        case .en: return "Monitor temperatures while auto cooling is on"
        case .ru: return "Контроль температуры при включённом охлаждении"
        case .de: return "Temperatur bei automatischer Kühlung überwachen"
        case .es: return "Supervisar temperaturas durante la refrigeración automática"
        case .fr: return "Surveiller les températures pendant le refroidissement automatique"
        case .it: return "Monitorare le temperature durante il raffreddamento automatico"
        case .pl: return "Monitorowanie temperatur przy automatycznym chłodzeniu"
        case .pt: return "Monitorizar temperaturas durante o arrefecimento automático"
        case .tr: return "Otomatik soğutma sırasında sıcaklıkları izle"
        case .uk: return "Контроль температури під час автоохолодження"
        case .hy: return "Հետևել ջերմաստիճանին ինքնաշխատ հովացման ընթացքում"
        case .hi: return "ऑटो कूलिंग के दौरान तापमान की निगरानी"
        case .zhHans: return "自动散热时监测温度"
        case .zhHant: return "自動散熱時監測溫度"
        case .ja: return "自動冷却中に温度を監視"
        case .ko: return "자동 냉각 시 온도 모니터링"
        }
    }
    func minRPM(_ minimum: Int) -> String {
        switch self {
        case .en: return "Minimum \(minimum) RPM"
        case .ru: return "Минимум \(minimum) об/мин"
        case .de: return "Minimum \(minimum) U/min"
        case .es: return "Mínimo \(minimum) rpm"
        case .fr: return "Minimum \(minimum) tr/min"
        case .it: return "Minimo \(minimum) giri/min"
        case .pl: return "Minimum \(minimum) obr./min"
        case .pt: return "Mínimo \(minimum) rpm"
        case .tr: return "En düşük \(minimum) dev/dk"
        case .uk: return "Мінімум \(minimum) об/хв"
        case .hy: return "Նվազագույնը՝ \(minimum) պտ/ր"
        case .hi: return "न्यूनतम \(minimum) RPM"
        case .zhHans: return "最低 \(minimum) 转/分"
        case .zhHant: return "最低 \(minimum) 轉/分"
        case .ja: return "最低 \(minimum) rpm"
        case .ko: return "최저 \(minimum) RPM"
        }
    }
    func maxRPM(_ maximum: Int) -> String {
        switch self {
        case .en: return "Maximum \(maximum) RPM"
        case .ru: return "Максимум \(maximum) об/мин"
        case .de: return "Maximum \(maximum) U/min"
        case .es: return "Máximo \(maximum) rpm"
        case .fr: return "Maximum \(maximum) tr/min"
        case .it: return "Massimo \(maximum) giri/min"
        case .pl: return "Maksimum \(maximum) obr./min"
        case .pt: return "Máximo \(maximum) rpm"
        case .tr: return "En yüksek \(maximum) dev/dk"
        case .uk: return "Максимум \(maximum) об/хв"
        case .hy: return "Առավելագույնը՝ \(maximum) պտ/ր"
        case .hi: return "अधिकतम \(maximum) RPM"
        case .zhHans: return "最高 \(maximum) 转/分"
        case .zhHant: return "最高 \(maximum) 轉/分"
        case .ja: return "最高 \(maximum) rpm"
        case .ko: return "최고 \(maximum) RPM"
        }
    }
    var speedUnavailable: String {
        switch self {
        case .en: return "Speed unavailable"
        case .ru: return "Скорость недоступна"
        case .de: return "Drehzahl nicht verfügbar"
        case .es: return "Velocidad no disponible"
        case .fr: return "Vitesse indisponible"
        case .it: return "Velocità non disponibile"
        case .pl: return "Obroty niedostępne"
        case .pt: return "Velocidade indisponível"
        case .tr: return "Hız verisi yok"
        case .uk: return "Оберти невідомі"
        case .hy: return "Արագությունն անհայտ է"
        case .hi: return "गति उपलब्ध नहीं है"
        case .zhHans: return "无法获取转速"
        case .zhHant: return "無法取得轉速"
        case .ja: return "回転数を取得できません"
        case .ko: return "속도 정보 없음"
        }
    }
    var nominal: String {
        switch self {
        case .en: return "Normal"
        case .ru: return "В норме"
        case .de: return "Normal"
        case .es: return "Normal"
        case .fr: return "Normal"
        case .it: return "Normale"
        case .pl: return "Normalny"
        case .pt: return "Normal"
        case .tr: return "Normal"
        case .uk: return "У нормі"
        case .hy: return "Նորմալ"
        case .hi: return "सामान्य"
        case .zhHans: return "正常"
        case .zhHant: return "正常"
        case .ja: return "正常"
        case .ko: return "정상"
        }
    }
    var fair: String {
        switch self {
        case .en: return "Moderate"
        case .ru: return "Умеренный"
        case .de: return "Mäßig"
        case .es: return "Moderado"
        case .fr: return "Modéré"
        case .it: return "Moderato"
        case .pl: return "Umiarkowany"
        case .pt: return "Moderado"
        case .tr: return "Orta"
        case .uk: return "Помірне"
        case .hy: return "Չափավոր"
        case .hi: return "मध्यम"
        case .zhHans: return "适中"
        case .zhHant: return "適中"
        case .ja: return "やや高い"
        case .ko: return "보통"
        }
    }
    var serious: String {
        switch self {
        case .en: return "High"
        case .ru: return "Высокий"
        case .de: return "Hoch"
        case .es: return "Alto"
        case .fr: return "Élevé"
        case .it: return "Alto"
        case .pl: return "Wysoki"
        case .pt: return "Elevado"
        case .tr: return "Yüksek"
        case .uk: return "Високе"
        case .hy: return "Բարձր"
        case .hi: return "अधिक"
        case .zhHans: return "较高"
        case .zhHant: return "較高"
        case .ja: return "高い"
        case .ko: return "높음"
        }
    }
    var critical: String {
        switch self {
        case .en: return "Critical"
        case .ru: return "Критический"
        case .de: return "Kritisch"
        case .es: return "Crítico"
        case .fr: return "Critique"
        case .it: return "Critico"
        case .pl: return "Krytyczny"
        case .pt: return "Crítico"
        case .tr: return "Kritik"
        case .uk: return "Критичне"
        case .hy: return "Կրիտիկական"
        case .hi: return "गंभीर"
        case .zhHans: return "过热"
        case .zhHant: return "過熱"
        case .ja: return "危険"
        case .ko: return "위험"
        }
    }
    var unknown: String {
        switch self {
        case .en: return "Unknown"
        case .ru: return "Неизвестен"
        case .de: return "Unbekannt"
        case .es: return "Desconocido"
        case .fr: return "Inconnu"
        case .it: return "Sconosciuto"
        case .pl: return "Nieznany"
        case .pt: return "Desconhecido"
        case .tr: return "Bilinmiyor"
        case .uk: return "Невідоме"
        case .hy: return "Անհայտ"
        case .hi: return "अज्ञात"
        case .zhHans: return "未知"
        case .zhHant: return "未知"
        case .ja: return "不明"
        case .ko: return "알 수 없음"
        }
    }
    var background: String {
        switch self {
        case .en: return "Enable Boreal under App Background Activity in System Settings."
        case .ru: return "Включите Boreal в разделе «Активность фоновых приложений»."
        case .de: return "Aktiviere Boreal in den Systemeinstellungen unter Hintergrundaktivitäten."
        case .es: return "Permite la actividad de Boreal en segundo plano en Ajustes del Sistema."
        case .fr: return "Autorisez l’activité de Boreal en arrière-plan dans Réglages Système."
        case .it: return "Consenti l’attività in background di Boreal in Impostazioni di Sistema."
        case .pl: return "Zezwól na działanie Boreal w tle w Ustawieniach systemowych."
        case .pt: return "Permita a atividade do Boreal em segundo plano nas Definições do Sistema."
        case .tr: return "Sistem Ayarları’nda Boreal’ın arka planda çalışmasına izin verin."
        case .uk: return "Дозвольте фонову роботу Boreal у параметрах macOS."
        case .hy: return "macOS-ի կարգավորումներում թույլատրեք Boreal-ի ֆոնային աշխատանքը։"
        case .hi: return "सिस्टम सेटिंग्ज़ में Boreal को बैकग्राउंड में चलने दें।"
        case .zhHans: return "请在“系统设置”中允许 Boreal 在后台运行。"
        case .zhHant: return "請在「系統設定」中允許 Boreal 在背景執行。"
        case .ja: return "システム設定でBorealのバックグラウンド動作を許可してください。"
        case .ko: return "시스템 설정에서 Boreal의 백그라운드 활동을 허용하세요."
        }
    }
}

// Menu and language
extension Strings {
    var open: String {
        switch self {
        case .en: return "Open Boreal"
        case .ru: return "Открыть Boreal"
        case .de: return "Boreal öffnen"
        case .es: return "Abrir Boreal"
        case .fr: return "Ouvrir Boreal"
        case .it: return "Apri Boreal"
        case .pl: return "Otwórz Boreal"
        case .pt: return "Abrir Boreal"
        case .tr: return "Boreal’ı Aç"
        case .uk: return "Відкрити Boreal"
        case .hy: return "Բացել Boreal-ը"
        case .hi: return "Boreal खोलें"
        case .zhHans: return "打开 Boreal"
        case .zhHant: return "打開 Boreal"
        case .ja: return "Borealを開く"
        case .ko: return "Boreal 열기"
        }
    }
    var close: String {
        switch self {
        case .en: return "Close Window"
        case .ru: return "Закрыть окно"
        case .de: return "Fenster schließen"
        case .es: return "Cerrar ventana"
        case .fr: return "Fermer la fenêtre"
        case .it: return "Chiudi finestra"
        case .pl: return "Zamknij okno"
        case .pt: return "Fechar janela"
        case .tr: return "Pencereyi Kapat"
        case .uk: return "Закрити вікно"
        case .hy: return "Փակել պատուհանը"
        case .hi: return "विंडो बंद करें"
        case .zhHans: return "关闭窗口"
        case .zhHant: return "關閉視窗"
        case .ja: return "ウインドウを閉じる"
        case .ko: return "윈도우 닫기"
        }
    }
    var menuHint: String {
        switch self {
        case .en: return "\nClick to open Boreal or right-click for the menu"
        case .ru: return "\nНажмите для просмотра, правая кнопка для меню"
        case .de: return "\nKlick zum Öffnen, Rechtsklick für das Menü"
        case .es: return "\nHaz clic para abrir o clic derecho para ver el menú"
        case .fr: return "\nCliquez pour ouvrir Boreal ou faites un clic droit pour le menu"
        case .it: return "\nFai clic per aprire o clic destro per il menu"
        case .pl: return "\nKliknij, aby otworzyć. Prawy przycisk otwiera menu"
        case .pt: return "\nClique para abrir ou use o botão direito para ver o menu"
        case .tr: return "\nAçmak için tıklayın, menü için sağ tıklayın"
        case .uk: return "\nНатисніть, щоб відкрити, або клацніть правою кнопкою для меню"
        case .hy: return "\nՍեղմեք բացելու համար, աջ սեղմեք ցանկի համար"
        case .hi: return "\nखोलने के लिए क्लिक करें, मेनू के लिए राइट-क्लिक करें"
        case .zhHans: return "\n点按以打开，右键点按以显示菜单"
        case .zhHant: return "\n點按以打開，按右鍵以顯示選單"
        case .ja: return "\nクリックで開き、右クリックでメニューを表示"
        case .ko: return "\n클릭하여 열거나 우클릭하여 메뉴 보기"
        }
    }
    var endTest: String {
        switch self {
        case .en: return "End fan test"
        case .ru: return "Завершить тест"
        case .de: return "Lüftertest beenden"
        case .es: return "Finalizar la prueba"
        case .fr: return "Arrêter le test"
        case .it: return "Termina il test"
        case .pl: return "Zakończ test"
        case .pt: return "Terminar teste"
        case .tr: return "Fan testini bitir"
        case .uk: return "Завершити тест"
        case .hy: return "Ավարտել փորձարկումը"
        case .hi: return "पंखों का परीक्षण रोकें"
        case .zhHans: return "结束风扇测试"
        case .zhHant: return "結束風扇測試"
        case .ja: return "ファンテストを終了"
        case .ko: return "팬 테스트 종료"
        }
    }
    var disableCooling: String {
        switch self {
        case .en: return "Turn off auto cooling"
        case .ru: return "Отключить автоохлаждение"
        case .de: return "Automatische Kühlung ausschalten"
        case .es: return "Desactivar la refrigeración automática"
        case .fr: return "Désactiver le refroidissement automatique"
        case .it: return "Disattiva il raffreddamento automatico"
        case .pl: return "Wyłącz automatyczne chłodzenie"
        case .pt: return "Desativar arrefecimento automático"
        case .tr: return "Otomatik soğutmayı kapat"
        case .uk: return "Вимкнути автоохолодження"
        case .hy: return "Անջատել ինքնաշխատ հովացումը"
        case .hi: return "ऑटो कूलिंग बंद करें"
        case .zhHans: return "关闭自动散热"
        case .zhHant: return "關閉自動散熱"
        case .ja: return "自動冷却をオフにする"
        case .ko: return "자동 냉각 끄기"
        }
    }
    var enableCooling: String {
        switch self {
        case .en: return "Turn on auto cooling"
        case .ru: return "Включить автоохлаждение"
        case .de: return "Automatische Kühlung einschalten"
        case .es: return "Activar la refrigeración automática"
        case .fr: return "Activer le refroidissement automatique"
        case .it: return "Attiva il raffreddamento automatico"
        case .pl: return "Włącz automatyczne chłodzenie"
        case .pt: return "Ativar arrefecimento automático"
        case .tr: return "Otomatik soğutmayı aç"
        case .uk: return "Увімкнути автоохолодження"
        case .hy: return "Միացնել ինքնաշխատ հովացումը"
        case .hi: return "ऑटो कूलिंग चालू करें"
        case .zhHans: return "开启自动散热"
        case .zhHant: return "開啟自動散熱"
        case .ja: return "自動冷却をオンにする"
        case .ko: return "자동 냉각 켜기"
        }
    }
}

// Menu bar preferences
extension Strings {
    var menuBar: String {
        switch self {
        case .ru: return "Строка меню"
        case .en: return "Menu bar"
        case .de: return "Menüleiste"
        case .es: return "Barra de menús"
        case .fr: return "Barre des menus"
        case .it: return "Barra dei menu"
        case .pl: return "Pasek menu"
        case .pt: return "Barra de menus"
        case .tr: return "Menü çubuğu"
        case .uk: return "Смуга меню"
        case .hy: return "Ցանկի տող"
        case .hi: return "मेनू बार"
        case .zhHans: return "菜单栏"
        case .zhHant: return "選單列"
        case .ja: return "メニューバー"
        case .ko: return "메뉴 막대"
        }
    }
    var menuBarReadings: String {
        switch self {
        case .ru: return "Значок и данные"
        case .en: return "Icon and readings"
        case .de: return "Symbol und Werte"
        case .es: return "Icono y datos"
        case .fr: return "Icône et données"
        case .it: return "Icona e valori"
        case .pl: return "Ikona i dane"
        case .pt: return "Ícone e dados"
        case .tr: return "Simge ve veriler"
        case .uk: return "Значок і дані"
        case .hy: return "Պատկերակ և տվյալներ"
        case .hi: return "आइकन और आँकड़े"
        case .zhHans: return "图标和读数"
        case .zhHant: return "圖像和讀數"
        case .ja: return "アイコンと数値"
        case .ko: return "아이콘 및 수치"
        }
    }
    var menuBarIcon: String {
        switch self {
        case .ru: return "Только значок"
        case .en: return "Icon only"
        case .de: return "Nur Symbol"
        case .es: return "Solo icono"
        case .fr: return "Icône seule"
        case .it: return "Solo icona"
        case .pl: return "Tylko ikona"
        case .pt: return "Só o ícone"
        case .tr: return "Yalnızca simge"
        case .uk: return "Лише значок"
        case .hy: return "Միայն պատկերակ"
        case .hi: return "सिर्फ़ आइकन"
        case .zhHans: return "仅图标"
        case .zhHant: return "只顯示圖像"
        case .ja: return "アイコンのみ"
        case .ko: return "아이콘만"
        }
    }
    var menuBarHidden: String {
        switch self {
        case .ru: return "Скрыть полностью"
        case .en: return "Hide completely"
        case .de: return "Ausblenden"
        case .es: return "Ocultar todo"
        case .fr: return "Tout masquer"
        case .it: return "Nascondi tutto"
        case .pl: return "Ukryj wszystko"
        case .pt: return "Ocultar tudo"
        case .tr: return "Tümünü gizle"
        case .uk: return "Сховати все"
        case .hy: return "Թաքցնել ամեն ինչ"
        case .hi: return "सब छिपाएँ"
        case .zhHans: return "全部隐藏"
        case .zhHant: return "全部隱藏"
        case .ja: return "すべて非表示"
        case .ko: return "모두 가리기"
        }
    }
    var hiddenMenuHint: String {
        switch self {
        case .ru: return "Boreal продолжит работу в фоне. Чтобы вернуть окно, откройте Boreal через Spotlight или из «Программ». Для выхода нажмите ⌘Q."
        case .en: return "Boreal keeps running in the background. Reopen it from Spotlight or Applications. Press ⌘Q to quit."
        case .de: return "Boreal läuft im Hintergrund weiter. Öffne Boreal über Spotlight oder „Programme“. Beenden mit ⌘Q."
        case .es: return "Boreal sigue en segundo plano. Abre Boreal desde Spotlight o Aplicaciones. Pulsa ⌘Q para salir."
        case .fr: return "Boreal reste actif en arrière-plan. Rouvrez Boreal via Spotlight ou Applications. Appuyez sur ⌘Q pour quitter."
        case .it: return "Boreal resta attivo in background. Riaprilo da Spotlight o Applicazioni. Premi ⌘Q per uscire."
        case .pl: return "Boreal nadal działa w tle. Otwórz Boreal przez Spotlight lub z folderu Aplikacje. Aby zakończyć, naciśnij ⌘Q."
        case .pt: return "O Boreal continua a funcionar em segundo plano. Reabra-o no Spotlight ou em Aplicações. Prima ⌘Q para sair."
        case .tr: return "Boreal arka planda çalışmaya devam eder. Spotlight veya Uygulamalar’dan yeniden açabilirsiniz. Çıkmak için ⌘Q tuşlarına basın."
        case .uk: return "Boreal продовжить працювати у фоні. Відкрийте Boreal через Spotlight або з папки «Програми». Для виходу натисніть ⌘Q."
        case .hy: return "Boreal-ը կշարունակի աշխատել հետին պլանում։ Կրկին բացեք այն Spotlight-ի կամ «Ծրագրեր» պանակի միջոցով։ Դուրս գալու համար սեղմեք ⌘Q։"
        case .hi: return "Boreal बैकग्राउंड में चलता रहेगा। इसे Spotlight या ऐप्लिकेशन फ़ोल्डर से फिर खोलें। बंद करने के लिए ⌘Q दबाएँ।"
        case .zhHans: return "Boreal 会继续在后台运行。通过“聚焦”或“应用程序”重新打开 Boreal。按 ⌘Q 退出。"
        case .zhHant: return "Boreal 會繼續在背景執行。透過 Spotlight 或「應用程式」重新打開 Boreal。按 ⌘Q 結束。"
        case .ja: return "Borealはバックグラウンドで動作し続けます。Spotlightまたは「アプリケーション」から開けます。終了するには⌘Qを押してください。"
        case .ko: return "Boreal은 백그라운드에서 계속 실행됩니다. Spotlight 또는 응용 프로그램에서 다시 열 수 있습니다. 종료하려면 ⌘Q를 누르세요."
        }
    }
}

extension Strings {
    var setupGuide:String {
        switch self {
        case .en:return "To set up fan control, quit Boreal and open Boreal Installer."
        case .ru:return "Чтобы настроить управление вентиляторами, закройте Boreal и откройте Boreal Installer."
        case .de:return "Für die Lüftersteuerung Boreal beenden und Boreal Installer öffnen."
        case .es:return "Para controlar los ventiladores, cierra Boreal y abre Boreal Installer."
        case .fr:return "Pour régler les ventilateurs, quittez Boreal et ouvrez Boreal Installer."
        case .it:return "Per gestire le ventole, chiudi Boreal e apri Boreal Installer."
        case .pl:return "Aby sterować wentylatorami, zamknij Boreal i otwórz Boreal Installer."
        case .pt:return "Para controlar as ventoinhas, feche o Boreal e abra o Boreal Installer."
        case .tr:return "Fan kontrolü için Boreal’i kapatıp Boreal Installer’ı açın."
        case .uk:return "Для керування вентиляторами закрийте Boreal і відкрийте Boreal Installer."
        case .hy:return "Օդափոխիչները կառավարելու համար փակեք Boreal-ը և բացեք Boreal Installer-ը։"
        case .hi:return "फ़ैन नियंत्रित करने के लिए Boreal बंद करें और Boreal Installer खोलें।"
        case .zhHans:return "如需设置风扇控制，请退出 Boreal 并打开 Boreal Installer。"
        case .zhHant:return "如需設定風扇控制，請結束 Boreal 並開啟 Boreal Installer。"
        case .ja:return "ファン制御を設定するには Boreal を終了し、Boreal Installer を開きます。"
        case .ko:return "팬을 제어하려면 Boreal을 종료하고 Boreal Installer를 여세요."
        }
    }
}
