// SPDX-License-Identifier: GPL-3.0-only
import Foundation

struct UpdateLabels {
    let daily,check,checking,current,available,failure,later,page:String
}

extension Strings {
    var updates:UpdateLabels {
        switch self {
        case .en:
            return .init(daily:"Check for updates daily",check:"Check for Updates…",checking:"Checking GitHub…",
                current:"Boreal is up to date",available:"Update available",failure:"Couldn’t check for updates",later:"Later",page:"View on GitHub")
        case .ru:
            return .init(daily:"Проверять обновления ежедневно",check:"Проверить обновления…",checking:"Проверяем GitHub…",
                current:"Установлена актуальная версия",available:"Доступно обновление",failure:"Не удалось проверить обновления",later:"Позже",page:"Открыть на GitHub")
        case .uk:
            return .init(daily:"Щодня перевіряти оновлення",check:"Перевірити оновлення…",checking:"Перевіряємо GitHub…",
                current:"Встановлено актуальну версію",available:"Доступне оновлення",failure:"Не вдалося перевірити оновлення",later:"Пізніше",page:"Відкрити на GitHub")
        case .de:
            return .init(daily:"Täglich nach Updates suchen",check:"Nach Updates suchen…",checking:"GitHub wird geprüft…",
                current:"Boreal ist auf dem neuesten Stand",available:"Update verfügbar",failure:"Suche nach Updates fehlgeschlagen",later:"Später",page:"Auf GitHub ansehen")
        case .es:
            return .init(daily:"Buscar actualizaciones a diario",check:"Buscar actualizaciones…",checking:"Consultando GitHub…",
                current:"Boreal está al día",available:"Actualización disponible",failure:"No se pudieron buscar actualizaciones",later:"Más tarde",page:"Ver en GitHub")
        case .fr:
            return .init(daily:"Vérifier les mises à jour chaque jour",check:"Rechercher les mises à jour…",checking:"Vérification sur GitHub…",
                current:"Boreal est à jour",available:"Mise à jour disponible",failure:"Impossible de rechercher les mises à jour",later:"Plus tard",page:"Voir sur GitHub")
        case .it:
            return .init(daily:"Cerca aggiornamenti ogni giorno",check:"Cerca aggiornamenti…",checking:"Verifica su GitHub…",
                current:"Boreal è aggiornato",available:"Aggiornamento disponibile",failure:"Impossibile cercare aggiornamenti",later:"Più tardi",page:"Vedi su GitHub")
        case .pl:
            return .init(daily:"Codziennie sprawdzaj aktualizacje",check:"Sprawdź aktualizacje…",checking:"Sprawdzanie w GitHub…",
                current:"Boreal jest aktualny",available:"Dostępna aktualizacja",failure:"Nie udało się sprawdzić aktualizacji",later:"Później",page:"Otwórz w GitHub")
        case .pt:
            return .init(daily:"Verificar atualizações diariamente",check:"Verificar atualizações…",checking:"Consultando o GitHub…",
                current:"O Boreal está atualizado",available:"Atualização disponível",failure:"Não foi possível verificar atualizações",later:"Mais tarde",page:"Ver no GitHub")
        case .tr:
            return .init(daily:"Her gün güncellemeleri denetle",check:"Güncellemeleri Denetle…",checking:"GitHub denetleniyor…",
                current:"Boreal güncel",available:"Güncelleme var",failure:"Güncellemeler denetlenemedi",later:"Daha sonra",page:"GitHub’da aç")
        case .hy:
            return .init(daily:"Ամեն օր ստուգել թարմացումները",check:"Ստուգել թարմացումները…",checking:"Ստուգում GitHub-ում…",
                current:"Boreal-ը թարմացված է",available:"Առկա է թարմացում",failure:"Չհաջողվեց ստուգել թարմացումները",later:"Ավելի ուշ",page:"Բացել GitHub-ում")
        case .hi:
            return .init(daily:"रोज़ अपडेट की जाँच करें",check:"अपडेट की जाँच करें…",checking:"GitHub पर जाँच हो रही है…",
                current:"Boreal अप टू डेट है",available:"अपडेट उपलब्ध है",failure:"अपडेट की जाँच नहीं हो सकी",later:"बाद में",page:"GitHub पर देखें")
        case .zhHans:
            return .init(daily:"每天检查更新",check:"检查更新…",checking:"正在检查 GitHub…",
                current:"Boreal 已是最新版本",available:"有可用更新",failure:"无法检查更新",later:"稍后",page:"在 GitHub 上查看")
        case .zhHant:
            return .init(daily:"每天檢查更新",check:"檢查更新…",checking:"正在檢查 GitHub…",
                current:"Boreal 已是最新版本",available:"有可用的更新",failure:"無法檢查更新",later:"稍後",page:"在 GitHub 上檢視")
        case .ja:
            return .init(daily:"毎日アップデートを確認",check:"アップデートを確認…",checking:"GitHub を確認中…",
                current:"Boreal は最新です",available:"アップデートがあります",failure:"アップデートを確認できませんでした",later:"後で",page:"GitHub で表示")
        case .ko:
            return .init(daily:"매일 업데이트 확인",check:"업데이트 확인…",checking:"GitHub 확인 중…",
                current:"Boreal이 최신 버전입니다",available:"업데이트가 있습니다",failure:"업데이트를 확인할 수 없습니다",later:"나중에",page:"GitHub에서 보기")
        }
    }
}

struct DownloadLabels {
    let download,ready,install,failed,caution:String
}
extension Strings {
    var updateDownload:DownloadLabels {
        switch self {
        case .en:return .init(download:"Download",ready:"Download verified",install:"Open Installer",failed:"Update failed",caution:"No Developer ID or Apple notarization. SHA-256 cannot verify the publisher. After opening the installer, quit Boreal before updating.")
        case .ru:return .init(download:"Скачать",ready:"Файл проверен",install:"Открыть установщик",failed:"Ошибка обновления",caution:"Нет Developer ID и заверения Apple. SHA-256 не подтверждает издателя. После открытия установщика завершите Boreal перед обновлением.")
        case .uk:return .init(download:"Завантажити",ready:"Файл перевірено",install:"Відкрити інсталятор",failed:"Помилка оновлення",caution:"Немає Developer ID та засвідчення Apple. SHA-256 не підтверджує видавця. Відкривши інсталятор, закрийте Boreal перед оновленням.")
        case .de:return .init(download:"Laden",ready:"Download geprüft",install:"Installer öffnen",failed:"Update fehlgeschlagen",caution:"Ohne Developer ID und Apple-Notarisierung. SHA-256 bestätigt den Herausgeber nicht. Nach dem Öffnen des Installers Boreal vor dem Update beenden.")
        case .fr:return .init(download:"Télécharger",ready:"Fichier vérifié",install:"Ouvrir l’installeur",failed:"Échec de la mise à jour",caution:"Sans Developer ID ni notarisation Apple. SHA-256 ne confirme pas l’éditeur. Une fois l’installeur ouvert, quittez Boreal avant la mise à jour.")
        case .es:return .init(download:"Descargar",ready:"Descarga verificada",install:"Abrir instalador",failed:"Error al actualizar",caution:"Sin Developer ID ni notarización de Apple. SHA-256 no verifica la identidad del editor. Tras abrir el instalador, cierra Boreal antes de actualizar.")
        case .it:return .init(download:"Scarica",ready:"File verificato",install:"Apri installer",failed:"Aggiornamento fallito",caution:"Senza Developer ID né autenticazione Apple. SHA-256 non conferma l’editore. Dopo aver aperto l’installer, esci da Boreal prima di aggiornare.")
        case .pl:return .init(download:"Pobierz",ready:"Plik zweryfikowany",install:"Otwórz instalator",failed:"Błąd aktualizacji",caution:"Brak Developer ID i notaryzacji Apple. SHA-256 nie potwierdza wydawcy. Po otwarciu instalatora zakończ Boreal przed aktualizacją.")
        case .pt:return .init(download:"Baixar",ready:"Arquivo verificado",install:"Abrir instalador",failed:"Falha na atualização",caution:"Sem Developer ID ou notarização da Apple. SHA-256 não confirma o editor. Após abrir o instalador, encerre o Boreal antes de atualizar.")
        case .tr:return .init(download:"İndir",ready:"Dosya doğrulandı",install:"Yükleyiciyi aç",failed:"Güncelleme başarısız",caution:"Developer ID ve Apple onayı yok. SHA-256 yayıncıyı doğrulamaz. Yükleyiciyi açtıktan sonra güncellemeden önce Boreal’dan çıkın.")
        case .hy:return .init(download:"Ներբեռնել",ready:"Ֆայլը ստուգված է",install:"Բացել տեղադրիչը",failed:"Թարմացումը ձախողվեց",caution:"Չկա Developer ID կամ Apple-ի վավերացում։ SHA-256-ը չի հաստատում հրատարակչին։ Տեղադրիչը բացելուց հետո փակեք Boreal-ը թարմացումից առաջ։")
        case .hi:return .init(download:"डाउनलोड करें",ready:"फ़ाइल सत्यापित हुई",install:"इंस्टॉलर खोलें",failed:"अपडेट विफल रहा",caution:"Developer ID और Apple का नोटरीकरण नहीं है। SHA-256 प्रकाशक की पुष्टि नहीं करता। इंस्टॉलर खोलने के बाद अपडेट से पहले Boreal बंद करें।")
        case .zhHans:return .init(download:"下载",ready:"文件已验证",install:"打开安装器",failed:"更新失败",caution:"无 Developer ID 签名或 Apple 公证。SHA-256 无法验证发布者。打开安装器后，请先退出 Boreal 再更新。")
        case .zhHant:return .init(download:"下載",ready:"檔案已驗證",install:"打開安裝程式",failed:"更新失敗",caution:"無 Developer ID 簽章或 Apple 公證。SHA-256 無法驗證發行者。打開安裝程式後，請先結束 Boreal 再更新。")
        case .ja:return .init(download:"ダウンロード",ready:"ファイルを確認しました",install:"インストーラを開く",failed:"アップデート失敗",caution:"Developer ID 署名と Apple の公証はありません。SHA-256 では発行者を確認できません。インストーラを開いた後、更新前に Boreal を終了してください。")
        case .ko:return .init(download:"다운로드",ready:"파일 확인 완료",install:"설치 프로그램 열기",failed:"업데이트 실패",caution:"Developer ID 서명과 Apple 공증이 없습니다. SHA-256은 배포자를 확인하지 않습니다. 설치 프로그램을 연 후 업데이트 전에 Boreal을 종료하세요.")
        }
    }
}
